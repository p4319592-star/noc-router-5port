`timescale 1ns/1ps
// Dimension-Order XY Routing Logic for a 5-Port 2D-Mesh NoC Router
// Port encoding: 0=North, 1=South, 2=East, 3=West, 4=Local
module xy_route #(
    parameter [1:0] CUR_X = 2'd1,
    parameter [1:0] CUR_Y = 2'd1
) (
    input  wire [1:0] dst_x,
    input  wire [1:0] dst_y,
    output reg  [2:0] out_port
);

    localparam [2:0] PORT_N = 3'd0;
    localparam [2:0] PORT_S = 3'd1;
    localparam [2:0] PORT_E = 3'd2;
    localparam [2:0] PORT_W = 3'd3;
    localparam [2:0] PORT_L = 3'd4;

    always @(*) begin
        if (dst_x > CUR_X) begin
            out_port = PORT_E;
        end else if (dst_x < CUR_X) begin
            out_port = PORT_W;
        end else if (dst_y > CUR_Y) begin
            out_port = PORT_N;
        end else if (dst_y < CUR_Y) begin
            out_port = PORT_S;
        end else begin
            out_port = PORT_L;
        end
    end

endmodule
