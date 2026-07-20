`timescale 1ns / 1ps

module fir_genvar_pipelined #(
    parameter M = 100,
    parameter A = 2,
    parameter B = 14
)(
    input  wire clk,
    input  wire rst,
    input  wire [A+B-1:0] x_in,
    input  wire [M*(A+B)-1:0] coeff_in,
    output wire [A+B-1:0] y_out
);
    localparam WIDTH = A + B;

    wire [WIDTH-1:0] cummulative_sum [-1:M-1];
    wire [WIDTH-1:0] delay_line_x [-1:M-1];

    assign cummulative_sum[-1] = 0;
    assign delay_line_x[-1] = x_in;
    assign y_out = cummulative_sum[M-1];

    genvar g;
    generate
        for (g = 0; g < M; g = g + 1) begin : conv_gen
            FFB_pipelined #(
                .A(A),
                .B(B)
            ) FFB_instance (
                .clk(clk),
                .rst(rst),
                .x_in(delay_line_x[g - 1]),
                .h_in(coeff_in[g*WIDTH +: WIDTH]),
                .accum_in(cummulative_sum[g - 1]),
                .x_out(delay_line_x[g]),
                .accum_out(cummulative_sum[g])
            );
        end
    endgenerate
endmodule


// Filter Function Block
module FFB_pipelined #(
    parameter A = 2,
    parameter B = 14
) (
    input  wire clk,
    input  wire rst,
    input  wire [A+B-1:0] x_in,
    input  wire [A+B-1:0] h_in,
    input  wire [A+B-1:0] accum_in,
    output reg  [A+B-1:0] x_out,
    output reg  [A+B-1:0] accum_out 
);
    localparam WIDTH = A + B;
    
    wire [WIDTH-1:0] accum_next;
    reg  [WIDTH-1:0] x_delay;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_delay   <= 0;
            x_out     <= 0;
            accum_out <= 0;
        end else begin
            x_delay   <= x_in;
            x_out     <= x_delay; 
            accum_out <= accum_next;
        end
    end

    wire [WIDTH-1:0] x_mul_h;
    
    FP_MUL #(.A1(A), .B1(B), .A2(A), .B2(B)) mac_multiplier (
        .in1(x_in),
        .in2(h_in),
        .product(x_mul_h)
    );

    FP_ADD #(.A1(A), .B1(B), .A2(A), .B2(B)) mac_adder (
        .in1(x_mul_h),
        .in2(accum_in),
        .sum(accum_next)
    );
endmodule