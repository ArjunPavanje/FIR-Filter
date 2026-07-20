module fir_direct_pipelined_2 #(
    parameter M = 100,
    parameter A = 2,
    parameter B = 14
)(
    input  wire clk,
    input  wire rst,
    input  wire [A+B-1:0] x_in,
    input  wire [M*(A+B)-1:0] coeff_in,
    output reg  [A+B-1:0] y_out
);
    localparam WIDTH = A + B;

    localparam LOAD = 0;
    localparam MAC = 1;

    reg state;
    integer tap_index;
    integer count; // Tracks overall cycles independently of the memory index
    
    reg [WIDTH-1:0] cummulative_sum;
    reg [WIDTH-1:0] prod_reg; // Pipeline register

    reg [WIDTH-1:0] delay_line [0:M-1];

    // Dynamically slice to obtain current coefficient from the flattened input vector
    wire [WIDTH-1:0] h_k = coeff_in[tap_index * WIDTH +: WIDTH];
    wire [WIDTH-1:0] current_product;
    wire [WIDTH-1:0] current_sum;

    // MAC sequence - Multiplier phase
    FP_MUL #(.A1(A), .B1(B), .A2(A), .B2(B)) 
    mac_multiplier (
        .in1(delay_line[tap_index]),
        .in2(h_k),
        .product(current_product)
    );

    // MAC sequence - Adder phase (Delayed by prod_reg)
    FP_ADD #(.A1(A), .B1(B), .A2(A), .B2(B)) 
    mac_adder (
        .in1(cummulative_sum),
        .in2(prod_reg),
        .sum(current_sum)
    );

    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= LOAD;
            tap_index <= 0;
            count <= 0;
            cummulative_sum <= 0;
            prod_reg <= 0;
            y_out <= 0;
            for (i = 0; i < M; i = i + 1) begin
                delay_line[i] <= 0;
            end
        end else begin
            case (state)
                // Conveyer belt action
                LOAD: begin
                    delay_line[0] <= x_in;
                    for (i = 1; i < M; i = i + 1) begin
                        delay_line[i] <= delay_line[i-1];
                    end
                    
                    cummulative_sum <= 0;
                    prod_reg <= 0;
                    tap_index <= 0;
                    count <= 0;
                    state <= MAC;
                end
                // Multiply and Accumulate (Pipelined)
                MAC: begin
                    // Clock the product into the pipeline register
                    prod_reg <= current_product;
                    cummulative_sum <= current_sum;
                    count <= count + 1;
                    
                    // Prevent reading out of bounds on the pipeline flush cycle
                    if (tap_index < M - 1) begin
                        tap_index <= tap_index + 1;
                    end

                    // Exit condition 
                    if (count == M) begin
                        y_out <= current_sum;
                        state <= LOAD;
                    end
                end
            endcase
        end
    end
endmodule