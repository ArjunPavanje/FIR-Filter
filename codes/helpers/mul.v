module FP_MUL #(
    parameter A1       = 3,
    parameter B1       = 14,
    parameter A2       = 5,
    parameter B2       = 12,
    parameter MAX_INT  = (A1 > A2) ? A1 : A2,
    parameter MAX_FRAC = (B1 > B2) ? B1 : B2,
    parameter WIDTH    = MAX_INT + MAX_FRAC
)(
    input  [A1+B1-1:0] in1,
    input  [A2+B2-1:0] in2,
    output [WIDTH-1:0]  product
);
    localparam FULL  = A1 + B1 + A2 + B2;
    localparam SHIFT = B1 + B2 - MAX_FRAC;

    wire sign1 = in1[A1+B1-1];
    wire sign2 = in2[A2+B2-1];
    wire sign  = sign1 ^ sign2;

    wire [A1+B1-1:0] in1_unsigned = sign1 ? (~in1 + 1) : in1;
    wire [A2+B2-1:0] in2_unsigned = sign2 ? (~in2 + 1) : in2;

    wire [FULL-1:0]  full_product    = in1_unsigned * in2_unsigned;
    wire [WIDTH-1:0] unsigned_product = full_product[SHIFT +: WIDTH];

    assign product = sign ? (~unsigned_product + 1) : unsigned_product;

endmodule