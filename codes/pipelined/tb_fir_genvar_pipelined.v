`timescale 1ns / 1ps

module tb_fir_genvar_pipelined;
    parameter A = 2;
    parameter B = 14;
    parameter M = 100;
    localparam WIDTH = A + B;

    reg clk;
    reg rst;
    reg [WIDTH-1:0] x_in;
    wire [WIDTH-1:0] y_out;
    reg [M*WIDTH-1:0] flat_coeffs;
    reg [63:0] coeff_float_bits;
    wire [WIDTH-1:0] coeff_fixed_wire;
    
    reg [63:0] signal_float_bits;
    wire [WIDTH-1:0] signal_fixed_wire;

    // Fixed-point conversion instantiations 
    float_to_fixed #(.A(A), .B(B)) coeff_conv (
        .num(coeff_float_bits),
        .fixed_point_result(coeff_fixed_wire)
    );

    float_to_fixed #(.A(A), .B(B)) input_conv (
        .num(signal_float_bits),
        .fixed_point_result(signal_fixed_wire)
    );

    fir_genvar_pipelined #(.M(M), .A(A), .B(B)) dut (
        .clk(clk),
        .rst(rst),
        .x_in(x_in),
        .coeff_in(flat_coeffs),
        .y_out(y_out)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    integer i, coeff_fd, scan_code;
    real temp_real;
    integer sample_idx, in_fd, output_file;
    
    task process_signal;
        input [1023:0] in_file;
        input [1023:0] out_file;
        begin
            in_fd = $fopen(in_file, "r");
            output_file = $fopen(out_file, "w");

            rst = 1; 
            x_in = 0; 
            repeat(2) @(posedge clk);
            @(negedge clk);
            rst = 0;

            // We run for 500 samples + M cycles to let the pipeline flush entirely. 
            for (sample_idx = 0; sample_idx < 500 + M; sample_idx = sample_idx + 1) begin
                if (sample_idx < 500) begin
                    scan_code = $fscanf(in_fd, "%f", temp_real);
                    signal_float_bits = $realtobits(temp_real);
                    #1; 
                    x_in = signal_fixed_wire;
                end else begin
                    // Feed zeros to flush the final valid outputs through the M-stage pipeline 
                    x_in = 0;
                end
                
                @(posedge clk);
                // Start writing at sample_idx = M - 1 to capture the very first valid sample
                if (sample_idx >= M - 1) begin
                    #1;
                    $fwrite(output_file, "%0d\n", $signed(y_out));
                end
            end
            
            $fclose(in_fd);
            $fclose(output_file);
        end
    endtask

    initial begin
        coeff_fd = $fopen("../../inputs/coefficients.csv", "r");
        for (i = 0; i < M; i = i + 1) begin
            scan_code = $fscanf(coeff_fd, "%f", temp_real);
            coeff_float_bits = $realtobits(temp_real);
            #1; 
            flat_coeffs[i*WIDTH +: WIDTH] = coeff_fixed_wire;
        end
        $fclose(coeff_fd);

        #10;
        process_signal("../../inputs/signal_950.csv",  "../../outputs/verilog_genvar_pipelined_out_950.csv");
        process_signal("../../inputs/signal_1100.csv", "../../outputs/verilog_genvar_pipelined_out_1100.csv");
        process_signal("../../inputs/signal_2000.csv", "../../outputs/verilog_genvar_pipelined_out_2000.csv"); // Used 2000 as per your source code 
        
        $display("Parallel Pipelined Genvar Simulation Complete.");
        $finish;
    end
endmodule