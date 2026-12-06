`timescale 1ns/1ps
// Simple synchronous FIFO for one Virtual Channel (Verilog-2001)
module vc_fifo #(
    parameter WIDTH = 16,
    parameter DEPTH = 4,
    parameter CNT_W = 3  // $clog2(DEPTH+1), e.g., 3 bits for DEPTH=4 (0..4)
) (
    input  wire             clk,
    input  wire             rst_n,
    input  wire             wr_en,
    input  wire [WIDTH-1:0] wr_data,
    input  wire             rd_en,
    output wire [WIDTH-1:0] rd_data,
    output wire             full,
    output wire             empty,
    output reg  [CNT_W-1:0] count
);

    localparam PTR_W = (DEPTH <= 2) ? 1 :
                       (DEPTH <= 4) ? 2 :
                       (DEPTH <= 8) ? 3 : 4;

    reg [WIDTH-1:0] mem [0:DEPTH-1];
    reg [PTR_W-1:0] wr_ptr;
    reg [PTR_W-1:0] rd_ptr;

    wire do_write = wr_en && !full;
    wire do_read  = rd_en && !empty;

    assign full    = (count == DEPTH[CNT_W-1:0]);
    assign empty   = (count == {CNT_W{1'b0}});
    assign rd_data = mem[rd_ptr];

    integer i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= {PTR_W{1'b0}};
            rd_ptr <= {PTR_W{1'b0}};
            count  <= {CNT_W{1'b0}};
            for (i = 0; i < DEPTH; i = i + 1) begin
                mem[i] <= {WIDTH{1'b0}};
            end
        end else begin
            if (do_write) begin
                mem[wr_ptr] <= wr_data;
                wr_ptr <= (wr_ptr == DEPTH[PTR_W-1:0] - 1'b1) ? {PTR_W{1'b0}} : (wr_ptr + 1'b1);
            end
            if (do_read) begin
                rd_ptr <= (rd_ptr == DEPTH[PTR_W-1:0] - 1'b1) ? {PTR_W{1'b0}} : (rd_ptr + 1'b1);
            end
            case ({do_write, do_read})
                2'b10:   count <= count + 1'b1;
                2'b01:   count <= count - 1'b1;
                default: count <= count;
            endcase
        end
    end

endmodule
