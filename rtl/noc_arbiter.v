`timescale 1ns/1ps
// Output-port Arbiter for 5-Port NoC Router (Verilog-2001)
// Supports 10 requesters (5 input ports x 2 VCs)
// ARB_MODE = 0: Basic Round-Robin
// ARB_MODE = 1: Congestion-Aware Adaptive (queue occupancy + anti-starvation age boost)
module noc_arbiter #(
    parameter NUM_REQ  = 10,
    parameter CNT_W    = 3,
    parameter AGE_W    = 4,
    parameter ARB_MODE = 0
) (
    input  wire                       clk,
    input  wire                       rst_n,
    input  wire [NUM_REQ-1:0]         req,
    input  wire [NUM_REQ*CNT_W-1:0]   occ,
    input  wire [NUM_REQ*AGE_W-1:0]   age,
    output reg                        grant_valid,
    output reg  [NUM_REQ-1:0]         grant,
    output reg  [3:0]                 grant_idx
);

    reg [3:0] rr_ptr;

    integer k;
    integer idx;
    reg [3:0] best_idx;
    reg [3:0] best_score;
    reg [CNT_W-1:0] cur_occ;
    reg [AGE_W-1:0] cur_age;
    reg [3:0] cur_score;
    reg found;

    always @(*) begin
        grant_valid = 1'b0;
        grant       = {NUM_REQ{1'b0}};
        grant_idx   = 4'd0;
        best_idx    = 4'd0;
        best_score  = 4'd0;
        found       = 1'b0;

        for (k = 0; k < NUM_REQ; k = k + 1) begin
            idx = {28'd0, rr_ptr} + k;
            if (idx >= NUM_REQ) begin
                idx = idx - NUM_REQ;
            end

            if (req[idx]) begin
                if (ARB_MODE == 0) begin
                    // Basic Round-Robin: first active requester from rr_ptr wins
                    if (!found) begin
                        found    = 1'b1;
                        best_idx = idx[3:0];
                    end
                end else begin
                    // Adaptive Congestion-Aware: highest (occupancy + age_boost) wins
                    cur_occ = occ[idx*CNT_W +: CNT_W];
                    cur_age = age[idx*AGE_W +: AGE_W];
                    if (cur_age >= 4'd8) begin
                        cur_score = {1'b0, cur_occ} + 4'd4;
                    end else begin
                        cur_score = {1'b0, cur_occ} + {2'b00, cur_age[3:2]};
                    end

                    if (!found || (cur_score > best_score)) begin
                        found      = 1'b1;
                        best_idx   = idx[3:0];
                        best_score = cur_score;
                    end
                end
            end
        end

        if (found) begin
            grant_valid     = 1'b1;
            grant[best_idx] = 1'b1;
            grant_idx       = best_idx;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rr_ptr <= 4'd0;
        end else if (grant_valid) begin
            if (grant_idx == (NUM_REQ - 1)) begin
                rr_ptr <= 4'd0;
            end else begin
                rr_ptr <= grant_idx + 4'd1;
            end
        end
    end

endmodule
