`timescale 1ns / 1ps

module tb_fir_direct_pipelined;
    parameter A = 2;
    parameter B = 14;
    parameter M = 100;
    localparam WIDTH = A + B;

    reg clk;
    reg rst;
    reg en;
    reg [WIDTH-1:0] x_in;
    wire [WIDTH-1:0] y_out;
    wire valid_out;
    reg [M*WIDTH-1:0] flat_coeffs;

    reg [63:0] coeff_float_bits;
    wire [WIDTH-1:0] coeff_fixed_wire;
    
    reg [63:0] signal_float;
    wire [WIDTH-1:0] signal_fixed;

    float_to_fixed #(.A(A), .B(B)) coeff_conv (
        .num(coeff_float_bits),
        .fixed_point_result(coeff_fixed_wire)
    );

    float_to_fixed #(.A(A), .B(B)) input_conv (
        .num(signal_float),
        .fixed_point_result(signal_fixed)
    );

    // Instantiate the modified pipelined FIR module
    fir_direct_pipelined #(.M(M), .A(A), .B(B)) dut (
        .clk(clk),
        .rst(rst),
        .en(en),
        .x_in(x_in),
        .coeff_in(flat_coeffs),
        .y_out(y_out),
        .valid_out(valid_out)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    integer i, coeff_fd, temp1;
    real x_file;
    integer in_fd, output_file;
    

    always @(posedge clk) begin
        if (!rst && valid_out && output_file != 0) begin
            $fwrite(output_file, "%0d\n", $signed(y_out));
        end
    end

    task process_signal;
        input [1023:0] in_file;
        input [1023:0] out_file;
        begin
            in_fd = $fopen(in_file, "r");
            output_file = $fopen(out_file, "w");

            rst = 1; 
            en = 0;
            x_in = 0; 
            repeat(2) @(posedge clk);
            
            rst = 0;


            temp1 = $fscanf(in_fd, "%f", x_file);
            while (temp1 == 1) begin
                en = 1;
                signal_float = $realtobits(x_file);
                #1; // Allow float_to_fixed to update
                x_in = signal_fixed;
                
                @(negedge clk);
                temp1 = $fscanf(in_fd, "%f", x_file);
            end
            
            // Flush the pipeline by continuing to clock until valid_out drops
            en = 0;
            x_in = 0;
            repeat (M + 2) @(negedge clk);

            $fclose(in_fd);
            $fclose(output_file);
            output_file = 0; // Prevent accidental writes between signals
        end
    endtask

    initial begin
        output_file = 0;
        coeff_fd = $fopen("../../inputs/coefficients.csv", "r");
        for (i = 0; i < M; i = i + 1) begin
            temp1 = $fscanf(coeff_fd, "%f", x_file);
            coeff_float_bits = $realtobits(x_file);
            #1; 
            flat_coeffs[i*WIDTH +: WIDTH] = coeff_fixed_wire;
        end
        $fclose(coeff_fd);

        #10;
        process_signal("../../inputs/signal_950.csv",  "../../outputs/verilog_direct_pipelined_out_950.csv");
        process_signal("../../inputs/signal_1100.csv", "../../outputs/verilog_direct_pipelined_out_1100.csv");
        process_signal("../../inputs/signal_2000.csv", "../../outputs/verilog_direct_pipelined_out_2000.csv");
        
        $display("Pipelined Simulation Complete.");
        $finish;
    end
endmodule


