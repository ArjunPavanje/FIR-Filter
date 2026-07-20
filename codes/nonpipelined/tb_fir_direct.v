module tb_fir_direct;
    parameter A = 2;
    parameter B = 14;
    parameter M = 100;
    localparam WIDTH = A + B;

    reg clk;
    reg rst;

    reg [WIDTH-1:0] x_in;
    wire [WIDTH-1:0] y_out;

    reg [M*WIDTH-1:0] flat_coeffs;
    
    reg [63:0] double_bits_in;
    wire [WIDTH-1:0] fixed_val_out;

    // We instantiate your module once and use it to translate the floats
    float_to_fixed #(.A(A), .B(B)) 
    converter (
        .num(double_bits_in),
        .fixed_point_result(fixed_val_out)
    );

    integer i, coeff_fd, scan_code;
    real temp_real;
    
    initial begin
        // Read floating-point coefficients and convert them dynamically
        coeff_fd = $fopen("../../inputs/coefficients.csv", "r");
        for (i = 0; i < M; i = i + 1) begin
            scan_code = $fscanf(coeff_fd, "%f", temp_real);
            
            // Push bits through your converter
            double_bits_in = $realtobits(temp_real);
            #1; // Let your combinational logic settle
            
            flat_coeffs[i*WIDTH +: WIDTH] = fixed_val_out;
        end
        $fclose(coeff_fd);
    end

    fir_direct #(.M(M), .A(A), .B(B)) 
    dut (
        .clk(clk),
        .rst(rst),
        .x_in(x_in),
        .coeff_in(flat_coeffs),
        .y_out(y_out)
    );

    always #5 clk = ~clk;

    integer sample_idx, in_fd, output_file;

    task process_signal;
        input [1023:0] in_file;
        input [1023:0] out_file;
        begin
            in_fd = $fopen(in_file, "r");
            output_file = $fopen(out_file, "w");

            rst = 1;
            x_in = 0;
            #20;
            rst = 0;

            for (sample_idx = 0; sample_idx < 500; sample_idx = sample_idx + 1) begin
                // 1. Read human-readable float from CSV
                scan_code = $fscanf(in_fd, "%f", temp_real);
                
                // 2. Convert to fixed point using your module
                double_bits_in = $realtobits(temp_real);
                #1; // Let your combinational logic settle
                
                @(negedge clk);
                
                // 3. Feed the fixed-point result into the FIR filter
                x_in = fixed_val_out;
                
                // Wait for 1 LOAD cycle + M MAC cycles
                repeat (M + 1) @(posedge clk);
                
                #1; // Minor delay to sample stable output
                
                // Super simplified output writing using $signed casting
                if (y_out !== {WIDTH{1'bx}}) begin
                    $fwrite(output_file, "%0d\n", $signed(y_out));
                end else begin
                    $fwrite(output_file, "0\n");
                end
            end
            
            $fclose(in_fd);
            $fclose(output_file);
        end
    endtask

    initial begin
        clk = 0;
        process_signal("../../inputs/signal_950.csv",  "../../outputs/verilog_direct_out_950.csv");
        process_signal("../../inputs/signal_1100.csv", "../../outputs/verilog_direct_out_1100.csv");
        process_signal("../../inputs/signal_2000.csv", "../../outputs/verilog_direct_out_2000.csv");
        $finish;
    end
endmodule
