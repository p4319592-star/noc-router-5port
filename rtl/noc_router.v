`timescale 1ns/1ps
// 5-Port Network-on-Chip Router with 2 Virtual Channels per Input Port (Verilog-2001)
// Ports: 0=North, 1=South, 2=East, 3=West, 4=Local
// Flit Format (16-bit default): [15:14]=dst_x, [13:12]=dst_y, [11:8]=src_id, [7:0]=payload
module noc_router #(
    parameter FLIT_W     = 16,
    parameter FIFO_DEPTH = 4,
    parameter [1:0] CUR_X = 2'd1,
    parameter [1:0] CUR_Y = 2'd1,
    parameter ARB_MODE   = 0  // 0 = Basic Round-Robin, 1 = Congestion-Aware Adaptive
) (
    input  wire                    clk,
    input  wire                    rst_n,

    // 5 Input Ports (each supports VC0 and VC1)
    input  wire [4:0]              in_valid,
    input  wire [4:0]              in_vc,
    input  wire [5*FLIT_W-1:0]     in_flit,
    output wire [9:0]              in_ready,   // [p*2 + vc]: buffer ready for port p, VC vc

    // 5 Output Ports
    output wire [4:0]              out_valid,
    output wire [4:0]              out_vc,
    output wire [5*FLIT_W-1:0]     out_flit,
    input  wire [9:0]              out_ready   // [o*2 + vc]: downstream VC ready for port o, VC vc
);

    localparam NUM_PORTS = 5;
    localparam NUM_VCS   = 2;
    localparam NUM_REQ   = NUM_PORTS * NUM_VCS; // 10
    localparam CNT_W     = 3; // Fits FIFO_DEPTH=4 (0..4)
    localparam AGE_W     = 4; // Saturating wait counter (0..15)

    // Flattened per-(port, vc) signals (index = p*2 + vc)
    wire [FLIT_W-1:0] head_flit   [0:NUM_REQ-1];
    wire              fifo_full   [0:NUM_REQ-1];
    wire              fifo_empty  [0:NUM_REQ-1];
    wire [CNT_W-1:0]  fifo_count  [0:NUM_REQ-1];
    wire [2:0]        route_port  [0:NUM_REQ-1];
    wire              fifo_rd_en  [0:NUM_REQ-1];
    reg  [AGE_W-1:0]  wait_age    [0:NUM_REQ-1];

    wire [NUM_REQ*CNT_W-1:0] occ_bus;
    wire [NUM_REQ*AGE_W-1:0] age_bus;

    genvar p, v;
    generate
        for (p = 0; p < NUM_PORTS; p = p + 1) begin : gen_port
            for (v = 0; v < NUM_VCS; v = v + 1) begin : gen_vc
                localparam IDX = p * NUM_VCS + v;

                wire wr_en_vc = in_valid[p] && (in_vc[p] == v[0]);
                wire [FLIT_W-1:0] wr_flit_vc = in_flit[p*FLIT_W +: FLIT_W];

                vc_fifo #(
                    .WIDTH(FLIT_W),
                    .DEPTH(FIFO_DEPTH),
                    .CNT_W(CNT_W)
                ) u_fifo (
                    .clk     (clk),
                    .rst_n   (rst_n),
                    .wr_en   (wr_en_vc),
                    .wr_data (wr_flit_vc),
                    .rd_en   (fifo_rd_en[IDX]),
                    .rd_data (head_flit[IDX]),
                    .full    (fifo_full[IDX]),
                    .empty   (fifo_empty[IDX]),
                    .count   (fifo_count[IDX])
                );

                assign in_ready[IDX] = !fifo_full[IDX];

                xy_route #(
                    .CUR_X(CUR_X),
                    .CUR_Y(CUR_Y)
                ) u_route (
                    .dst_x    (head_flit[IDX][FLIT_W-1 : FLIT_W-2]),
                    .dst_y    (head_flit[IDX][FLIT_W-3 : FLIT_W-4]),
                    .out_port (route_port[IDX])
                );

                assign occ_bus[IDX*CNT_W +: CNT_W] = fifo_count[IDX];
                assign age_bus[IDX*AGE_W +: AGE_W] = wait_age[IDX];

                always @(posedge clk or negedge rst_n) begin
                    if (!rst_n) begin
                        wait_age[IDX] <= {AGE_W{1'b0}};
                    end else if (fifo_empty[IDX] || fifo_rd_en[IDX]) begin
                        wait_age[IDX] <= {AGE_W{1'b0}};
                    end else if (wait_age[IDX] != {AGE_W{1'b1}}) begin
                        wait_age[IDX] <= wait_age[IDX] + 1'b1;
                    end
                end
            end
        end
    endgenerate

    // Per-output-port arbitration and crossbar muxing
    wire [NUM_REQ-1:0] arb_req   [0:NUM_PORTS-1];
    wire               arb_valid [0:NUM_PORTS-1];
    wire [NUM_REQ-1:0] arb_grant [0:NUM_PORTS-1];
    wire [3:0]         arb_idx   [0:NUM_PORTS-1];

    genvar o, r;
    generate
        for (o = 0; o < NUM_PORTS; o = o + 1) begin : gen_out
            for (r = 0; r < NUM_REQ; r = r + 1) begin : gen_req
                localparam VC_BIT = r % NUM_VCS;
                assign arb_req[o][r] = !fifo_empty[r] &&
                                       (route_port[r] == o[2:0]) &&
                                       out_ready[o*NUM_VCS + VC_BIT];
            end

            noc_arbiter #(
                .NUM_REQ  (NUM_REQ),
                .CNT_W    (CNT_W),
                .AGE_W    (AGE_W),
                .ARB_MODE (ARB_MODE)
            ) u_arb (
                .clk         (clk),
                .rst_n       (rst_n),
                .req         (arb_req[o]),
                .occ         (occ_bus),
                .age         (age_bus),
                .grant_valid (arb_valid[o]),
                .grant       (arb_grant[o]),
                .grant_idx   (arb_idx[o])
            );

            wire [FLIT_W-1:0] selected_flit = head_flit[arb_idx[o]];
            assign out_valid[o]                   = arb_valid[o];
            assign out_vc[o]                      = arb_valid[o] ? arb_idx[o][0] : 1'b0;
            assign out_flit[o*FLIT_W +: FLIT_W]   = arb_valid[o] ? selected_flit : {FLIT_W{1'b0}};
        end
    endgenerate

    // Combine output grants back to each input VC FIFO read-enable
    generate
        for (r = 0; r < NUM_REQ; r = r + 1) begin : gen_rd
            assign fifo_rd_en[r] = arb_grant[0][r] |
                                   arb_grant[1][r] |
                                   arb_grant[2][r] |
                                   arb_grant[3][r] |
                                   arb_grant[4][r];
        end
    endgenerate

endmodule
