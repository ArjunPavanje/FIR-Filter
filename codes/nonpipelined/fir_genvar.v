`timescale 1ns / 1ps

module fir_genvar #(
    parameter M = 100,
    parameter A = 2,
    parameter B = 14
)(
    input  wire clk,
    input  wire rst,
    input  wire en_in,
    input  wire [A+B-1:0] x_in,
    input  wire [M*(A+B)-1:0] coeff_in,
    output reg [A+B-1:0] y_out,
    output reg valid_out
);
    localparam WIDTH = A + B;

    // Internal arrays connecting the M tap stages
    wire [WIDTH-1:0] cummulative_sum [0:M];
    wire [WIDTH-1:0] delay_line_x [0:M];
    
    // Input boundary conditions
    assign cummulative_sum[0] = 0;
    assign delay_line_x[0]  = x_in;

    genvar i;
    generate
        for (i = 0; i < M; i = i + 1) begin : fir_via_genvar
            FFB #(
                .A(A),
                .B(B)
            ) tap_inst (
                .clk    (clk),
                .rst    (rst),
                .x_in   (delay_line_x[i]),
                .h_k    (coeff_in[i * WIDTH +: WIDTH]),
                .sum_in (cummulative_sum[i]),
                .x_out  (delay_line_x[i+1]),
                .sum_out(cummulative_sum[i+1])
            );
        end
    endgenerate

    // Final output capture
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y_out     <= 0;
            valid_out <= 0;
        end else begin
            y_out     <= cummulative_sum[M];
            valid_out <= en_in; // Align validity to match the 1-cycle delay of registering y_out
        end
    end
endmodule


//  FFB — Filter Function Block 
module FFB #(
    parameter A = 2,
    parameter B = 14
)(
    input  wire clk,
    input  wire rst,
    input  wire [A+B-1:0] x_in,
    input  wire [A+B-1:0] h_k,
    input  wire [A+B-1:0] sum_in,
    output reg  [A+B-1:0] x_out,
    output wire [A+B-1:0] sum_out 
);
    localparam WIDTH = A + B;
    wire [WIDTH-1:0] current_product;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_out <= 0;
        end else begin
            x_out <= x_in; 
        end
    end

    FP_MUL #(.A1(A), .B1(B), .A2(A), .B2(B)) mac_multiplier (
        .in1    (x_in),
        .in2    (h_k),
        .product(current_product)
    );

    FP_ADD #(.A1(A), .B1(B), .A2(A), .B2(B)) mac_adder (
        .in1    (current_product),
        .in2    (sum_in),
        .sum    (sum_out)
    );
endmodule