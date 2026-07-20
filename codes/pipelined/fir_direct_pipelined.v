module fir_direct_pipelined #(
    parameter M = 100,
    parameter A = 2,
    parameter B = 14,
    parameter WIDTH = A + B
)(
    input wire clk,
    input wire rst,
    input wire en,
    input wire [WIDTH-1:0] x_in,
    input wire [M*WIDTH-1:0] coeff_in, 
    output wire [WIDTH-1:0] y_out,
    output wire valid_out
);

    // Parameter instantiation
    localparam SUM_WIDTH = (2 * WIDTH) + 7; 
    localparam DELAY_LEN = (M > 1) ? (2 * M - 2) : 1;

    // Defining usefull registers
    reg [WIDTH-1:0] delay_line [0 : DELAY_LEN - 1];
    reg [SUM_WIDTH-1:0] accumilator [0 : M - 1];
    reg [M-1:0] valid_pipe;

    reg [WIDTH-1:0] tap_x [0 : M-1];
    reg [WIDTH-1:0] h_k [0 : M-1];
    reg [2*WIDTH-1:0] prod [0 : M-1];
    reg [SUM_WIDTH-1:0] prod_ext [0 : M-1];
    reg [SUM_WIDTH-1:0] accumilator_temp [0 : M-1];

    integer i;


    always @(*) begin
        for (i = 0; i < M; i = i + 1) begin
            // Filter coeffecient
            h_k[i] = coeff_in[i*WIDTH +: WIDTH];
            
            // Selecting from reg line
            tap_x[i] = (i==0) ? x_in : delay_line[2*i - 1];
            
            // Multiplication
            prod[i] = {{WIDTH{tap_x[i][WIDTH-1]}}, tap_x[i]} * {{WIDTH{h_k[i][WIDTH-1]}}, h_k[i]};
            
            // 4. Sign extention
            prod_ext[i] = {{(SUM_WIDTH - 2*WIDTH){prod[i][2*WIDTH-1]}}, prod[i]};
            
            // Accumilation
            accumilator_temp[i] = (i==0) ? prod_ext[i] : (accumilator[i-1] + prod_ext[i]);
        end
    end

    // Clocked part
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            valid_pipe <= 0;
            for (i = 0; i < DELAY_LEN; i = i + 1) delay_line[i] <= 0;
            for (i = 0; i < M; i = i + 1) accumilator[i] <= 0;
        end else begin
            valid_pipe <= {valid_pipe[M-2:0], en};

            delay_line[0] <= x_in;
            for (i = 1; i < DELAY_LEN; i = i + 1) begin
                delay_line[i] <= delay_line[i-1];
            end

            for (i = 0; i < M; i = i + 1) begin
                accumilator[i] <= accumilator_temp[i];
            end
        end
    end

    // Truncating output finally, returning outputs
    assign y_out = accumilator[M-1][B +: WIDTH];
    assign valid_out = valid_pipe[M-1];

endmodule