module tb_fir_optimized_pipelined_2;
    parameter A = 2;
    parameter B = 14;
    parameter M = 100;
    localparam WIDTH = A + B;

    reg clk;
    reg rst;
    reg [WIDTH-1:0] x_in;
    wire [WIDTH-1:0] y_out;

    // Converter for floats to fixed-point
    reg [63:0] float_bits;
    wire [WIDTH-1:0] fixed_bits;

    float_to_fixed #(.A(A), .B(B)) converter (
        .num(float_bits),
        .fixed_point_result(fixed_bits)
    );

    // Flattened coefficient bus (only half size for symmetry)
    reg [(M/2)*WIDTH-1:0] flat_coeffs;

    fir_optimized_pipelined_2 #(.M(M), .A(A), .B(B)) dut (
        .clk(clk), .rst(rst), .x_in(x_in), .coeff_in(flat_coeffs), .y_out(y_out)
    );

    always #5 clk = ~clk;

    integer i, fd, scan_code;
    real temp_float;

    initial begin
        fd = $fopen("../../inputs/coefficients.csv", "r");
        for (i = 0; i < M/2; i = i + 1) begin
            scan_code = $fscanf(fd, "%f", temp_float);
            float_bits = $realtobits(temp_float);
            #1;
            flat_coeffs[i*WIDTH +: WIDTH] = fixed_bits;
        end
        $fclose(fd);
    end

    integer sample_idx, in_fd, output_file;
    task process_signal;
        input [1023:0] in_file, out_file;
        begin
            in_fd = $fopen(in_file, "r");
            output_file = $fopen(out_file, "w");

            rst = 1; x_in = 0; #20; rst = 0;

            for (sample_idx = 0; sample_idx < 500; sample_idx = sample_idx + 1) begin
                @(negedge clk);
                scan_code = $fscanf(in_fd, "%f", temp_float);
                float_bits = $realtobits(temp_float);
                #1; 
                x_in = fixed_bits;

                // Wait for (1 LOAD + M/2 MAC + 2 Pipeline) cycles
                repeat ((M/2) + 3) @(posedge clk);
                
                #1;
                $fwrite(output_file, "%0d\n", $signed(y_out));
            end
            $fclose(in_fd); $fclose(output_file);
        end
    endtask

    initial begin
        clk = 0;
        process_signal("../../inputs/signal_950.csv",  "../../outputs/verilog_optimized_pipelined_out_950.csv");
        process_signal("../../inputs/signal_1100.csv", "../../outputs/verilog_optimized_pipelined_out_1100.csv");
        process_signal("../../inputs/signal_2000.csv", "../../outputs/verilog_optimized_pipelined_out_2000.csv");
        $finish;
    end
endmodule