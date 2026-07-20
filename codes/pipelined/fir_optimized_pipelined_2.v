module fir_optimized_pipelined_2 #(
    parameter M = 100,
    parameter A = 2,
    parameter B = 14
)(
    input  wire clk,
    input  wire rst,
    input  wire [A+B-1:0] x_in,
    input  wire [(M/2)*(A+B)-1:0] coeff_in,
    output reg  [A+B-1:0] y_out
);

    localparam WIDTH = A + B;
    localparam STATE_LOAD = 1'b0;
    localparam STATE_MAC  = 1'b1;

    reg state;
    integer tap_index;
    reg [31:0] tap_index_prod;

    reg [WIDTH-1:0] accumulator;
    reg [WIDTH-1:0] delay_line [0:M-1];

    // Pipeline registers
    reg [WIDTH-1:0] pre_add_sum_reg;
    reg [WIDTH-1:0] current_product_reg;

    // Safe indices to prevent out-of-bounds simulation warnings during pipeline drain
    wire [31:0] safe_tap_index = (tap_index < M/2) ? tap_index : (M/2 - 1);
    wire [31:0] safe_tap_prod  = (tap_index_prod < M/2) ? tap_index_prod : (M/2 - 1);

    // Slice current coefficient using delayed and bounded index
    wire [WIDTH-1:0] current_coeff = coeff_in[safe_tap_prod * WIDTH +: WIDTH];

    // MAC Datapath Wires
    wire [WIDTH-1:0] pre_add_sum;
    wire [WIDTH-1:0] current_product;
    wire [WIDTH-1:0] cummulative_sum;

    // 1. Add symmetric samples (Combinational)
    FP_ADD #(.A1(A), .B1(B), .A2(A), .B2(B)) 
    pre_adder (
        .in1(delay_line[safe_tap_index]),
        .in2(delay_line[M-1-safe_tap_index]),
        .sum(pre_add_sum)
    );

    // 2. Multiply registered sum by coefficient (Combinational)
    FP_MUL #(.A1(A), .B1(B), .A2(A), .B2(B)) 
    multiplier (
        .in1(pre_add_sum_reg),
        .in2(current_coeff),
        .product(current_product)
    );

    // 3. Accumulate with registered product (Combinational)
    FP_ADD #(.A1(A), .B1(B), .A2(A), .B2(B)) 
    accumulator_adder (
        .in1(accumulator),
        .in2(current_product_reg),
        .sum(cummulative_sum)
    );

    integer i;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= STATE_LOAD;
            tap_index <= 0;
            tap_index_prod <= 0;
            accumulator <= 0;
            pre_add_sum_reg <= 0;
            current_product_reg <= 0;
            y_out <= 0;
            for (i = 0; i < M; i = i + 1) begin
                delay_line[i] <= 0;
            end
        end else begin
            case (state)
                STATE_LOAD: begin
                    // Shift history and load new sample
                    delay_line[0] <= x_in;
                    for (i = 1; i < M; i = i + 1) begin
                        delay_line[i] <= delay_line[i-1];
                    end
                    
                    accumulator <= 0;
                    tap_index <= 0;
                    tap_index_prod <= 0;
                    pre_add_sum_reg <= 0;
                    current_product_reg <= 0;
                    state <= STATE_MAC;
                end

                STATE_MAC: begin
                    // Shift Datapath pipeline
                    tap_index <= tap_index + 1;
                    tap_index_prod <= tap_index;
                    pre_add_sum_reg <= pre_add_sum;
                    current_product_reg <= current_product;
                    accumulator <= cummulative_sum;

                    // Loop through half the taps for symmetry + 2 extra cycles for pipeline latency
                    if (tap_index == (M/2) + 1) begin
                        y_out <= cummulative_sum;
                        state <= STATE_LOAD;
                    end
                end
            endcase
        end
    end
endmodule