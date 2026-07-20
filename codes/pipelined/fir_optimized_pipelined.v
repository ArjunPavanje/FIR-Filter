module fir_optimized_pipelined #(
    parameter M = 100,
    parameter A = 2,
    parameter B = 14,
    parameter WIDTH = A + B
)(
    input wire clk,
    input wire rst,
    input wire en,
    input wire [WIDTH-1:0] x_in,
    input wire [(M/2)*WIDTH-1:0] coeff_in,
    output wire [WIDTH-1:0] y_out,
    output wire valid_out
);

    localparam HALF_M = M / 2;
    localparam SUM_WIDTH = (2 * WIDTH) + 7; 
    localparam DELAY_LEN = M - 1;

    // Registers
    reg [WIDTH-1:0] delay_line [0 : DELAY_LEN - 1];
    reg [SUM_WIDTH-1:0] accumilator [0 : HALF_M - 1];
    
    //  Extra delay line to perfectly match Direct FIR latency
    reg [SUM_WIDTH-1:0] out_delay [0 : HALF_M - 1]; 
    
    // Restored to full M length to match Direct FIR valid timing
    reg [M-1:0] valid_pipe;

    // Combinational Arrays
    reg [WIDTH-1:0] tap1 [0 : HALF_M-1];
    reg [WIDTH-1:0] h_k [0 : HALF_M-1];
    
    reg [WIDTH:0] pre_add [0 : HALF_M-1];
    reg [2*WIDTH:0] prod [0 : HALF_M-1];
    reg [SUM_WIDTH-1:0] prod_ext [0 : HALF_M-1];
    reg [SUM_WIDTH-1:0] accumilator_temp [0 : HALF_M-1];

    integer i;

    always @(*) begin
        for (i = 0; i < HALF_M; i = i + 1) begin
            h_k[i] = coeff_in[i*WIDTH +: WIDTH];
            
            tap1[i] = (i==0) ? x_in : delay_line[2*i - 1];
            pre_add[i] = {tap1[i][WIDTH-1], tap1[i]} + {delay_line[M-2][WIDTH-1], delay_line[M-2]};
            
            prod[i] = {{(2*WIDTH + 1 - (WIDTH+1)){pre_add[i][WIDTH]}}, pre_add[i]} * {{(2*WIDTH + 1 - WIDTH){h_k[i][WIDTH-1]}}, h_k[i]};
            prod_ext[i] = {{(SUM_WIDTH - (2*WIDTH + 1)){prod[i][2*WIDTH]}}, prod[i]};
            
            accumilator_temp[i] = (i==0) ? prod_ext[i] : (accumilator[i-1] + prod_ext[i]);
        end
    end

    // Clocked part
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            valid_pipe <= 0;
            for (i = 0; i < DELAY_LEN; i = i + 1) delay_line[i] <= 0;
            for (i = 0; i < HALF_M; i = i + 1) accumilator[i] <= 0;
            for (i = 0; i < HALF_M; i = i + 1) out_delay[i] <= 0;
        end else begin
            // Valid pipe shifts for M cycles now
            valid_pipe <= {valid_pipe[M-2:0], en};

            delay_line[0] <= x_in;
            for (i = 1; i < DELAY_LEN; i = i + 1) begin
                delay_line[i] <= delay_line[i-1];
            end

            for (i = 0; i < HALF_M; i = i + 1) begin
                accumilator[i] <= accumilator_temp[i];
            end
            
            // Shift the accumulator output through a delay to match latency
            out_delay[0] <= accumilator[HALF_M-1];
            for (i = 1; i < HALF_M; i = i + 1) begin
                out_delay[i] <= out_delay[i-1];
            end
        end
    end

    // Output is now taken from the end of the matching delay line
    assign y_out = out_delay[HALF_M-1][B +: WIDTH];
    assign valid_out = valid_pipe[M-1];

endmodule