module FP_SUB #(
    parameter A1 = 3,
    parameter B1 = 14,
    parameter MAX_INT = (A1 > A2) ? A1 : A2,
    parameter MAX_FRAC = (B1 > B2) ? B1 : B2,
    parameter WIDTH = MAX_INT + MAX_FRAC,
    parameter A2 = 5,
    parameter B2 = 12    
)(
    input [A1+B1-1:0] in1,
    input [A2+B2-1:0] in2,
    output [WIDTH-1:0] difference 
);
    // align decimal point
    // localparam MAX_INT = (A1 > A2) ? A1 : A2;
    //localparam MAX_FRAC = (B1 > B2) ? B1 : B2;
    // localparam WIDTH = MAX_INT + MAX_FRAC;

    //wire [WIDTH-1:0] in1_aligned = (MAX_INT == A1) ? ((MAX_FRAC == B1) ? ({{MAX_INT-A1{in1[A1+B1-1]}},in1, {MAX_FRAC-B1{1'b0}}}) : ({{MAX_INT-A1{in1[A1+B1-1]}},in1})) : ((MAX_FRAC == B1) ? ({in1, {MAX_FRAC-B1{1'b0}}}) : (in1));
    wire [WIDTH-1:0] in1_aligned = {{(MAX_INT-A1){in1[A1+B1-1]}},in1, {(MAX_FRAC-B1){1'b0}}};
    wire [WIDTH-1:0] in2_aligned = {{(MAX_INT-A2){in2[A2+B2-1]}},in2, {(MAX_FRAC-B2){1'b0}}};
    wire [WIDTH-1:0] in2_negated = ~in2_aligned + 1;
    // assign sum = in1_aligned + in2_aligned;
    adder_rc #(
        .N(WIDTH)
    ) ripple_carry_subtraction(
        .a(in1_aligned),
        .b(in2_negated),
        .cin(1'b0),
        .sum(difference)
    );

endmodule

module adder_rc #(
    parameter N = 19
)( 
    input [N-1:0] a, b,
    input cin,
    output [N-1:0] cout,
    output [N-1:0] sum );
	
    wire [N:0] c;
    assign c[0] = cin;
    genvar i;
    generate
        for(i=0; i<N; i=i+1) begin: ABC
            full_adder fadd(
                .a(a[i]),
                .b(b[i]),
                .cin(c[i]), 
                .cout(cout[i]),
                .sum(sum[i])
            );
            assign c[i+1] = cout[i];
        end
    endgenerate
endmodule

module full_adder( 
    input a, b, cin,
    output cout, sum );
	assign cout = (a&b)|(b&cin)|(cin&a);
    assign sum = a^b^cin;
endmodule

