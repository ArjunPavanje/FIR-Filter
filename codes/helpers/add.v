module FP_ADD #(
    parameter A1 = 3,
    parameter B1 = 14,
    parameter A2 = 5,                     // Moved A2 up
    parameter B2 = 12,                    // Moved B2 up
    parameter MAX_INT = (A1 > A2) ? A1 : A2,
    parameter MAX_FRAC = (B1 > B2) ? B1 : B2,
    parameter WIDTH = MAX_INT + MAX_FRAC
)(
    input [A1+B1-1:0] in1,
    input [A2+B2-1:0] in2,
    output [WIDTH-1:0] sum
);
    // align decimal point
    // localparam MAX_INT = (A1 > A2) ? A1 : A2;
    //localparam MAX_FRAC = (B1 > B2) ? B1 : B2;
    // localparam WIDTH = MAX_INT + MAX_FRAC;

    //wire [WIDTH-1:0] in1_aligned = (MAX_INT == A1) ? ((MAX_FRAC == B1) ? ({{MAX_INT-A1{in1[A1+B1-1]}},in1, {MAX_FRAC-B1{1'b0}}}) : ({{MAX_INT-A1{in1[A1+B1-1]}},in1})) : ((MAX_FRAC == B1) ? ({in1, {MAX_FRAC-B1{1'b0}}}) : (in1));
    wire [WIDTH-1:0] in1_aligned = {{(MAX_INT-A1){in1[A1+B1-1]}},in1, {(MAX_FRAC-B1){1'b0}}};
    wire [WIDTH-1:0] in2_aligned = {{(MAX_INT-A2){in2[A2+B2-1]}},in2, {(MAX_FRAC-B2){1'b0}}};

    assign sum = in1_aligned + in2_aligned;
endmodule

