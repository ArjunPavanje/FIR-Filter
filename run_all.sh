#!/bin/bash
set -e

DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR"

echo "=== [1/5] Generating values (coefficients, signals, scipy output) ==="
cd codes
python3 generate_values.py
# Move generated signals and coefficients to inputs directory
mv signal_*.csv signal_*.txt coefficients.csv coefficients.txt ../inputs/ 2>/dev/null || true
# Move scipy reference outputs to outputs directory
mv scipy_out_*.csv scipy_out_*.txt ../outputs/ 2>/dev/null || true

echo "=== [2/5] Compiling Non-Pipelined Verilog ==="
cd nonpipelined
iverilog -o sim_direct    tb_fir_direct.v    fir_direct.v    ../helpers/float_to_fixed.v ../helpers/add.v ../helpers/mul.v
iverilog -o sim_optimized tb_fir_optimized.v fir_optimized.v ../helpers/float_to_fixed.v ../helpers/add.v ../helpers/mul.v
iverilog -o sim_genvar    tb_fir_genvar.v    fir_genvar.v    ../helpers/float_to_fixed.v ../helpers/add.v ../helpers/mul.v

echo "=== [3/5] Compiling Pipelined Verilog === "
cd ../pipelined
iverilog -o sim_direct_pipelined    tb_fir_direct_pipelined_2.v    fir_direct_pipelined_2.v    ../helpers/float_to_fixed.v ../helpers/add.v ../helpers/mul.v
iverilog -o sim_optimized_pipelined tb_fir_optimized_pipelined_2.v fir_optimized_pipelined_2.v ../helpers/float_to_fixed.v ../helpers/add.v ../helpers/mul.v
iverilog -o sim_genvar_pipelined    tb_fir_genvar_pipelined.v    fir_genvar_pipelined.v    ../helpers/float_to_fixed.v ../helpers/add.v ../helpers/mul.v

echo "=== [4/5] Running Verilog simulations ==="
# Run nonpipelined
cd ../nonpipelined
vvp sim_direct
vvp sim_optimized
vvp sim_genvar
# Move nonpipelined simulation results
#mv verilog_direct_out_*.csv verilog_optimized_out_*.csv verilog_genvar_out_*.csv ../../outputs/ 2>/dev/null || true

# Run pipelined
cd ../pipelined
vvp sim_direct_pipelined
vvp sim_optimized_pipelined
vvp sim_genvar_pipelined
# Move pipelined simulation results
#mv verilog_direct_out_*.csv verilog_optimized_pipelined_2_out_*.csv verilog_genvar_pipelined_out_*.csv ../../outputs/ 2>/dev/null || true

echo "=== [5/5] Generating plots ==="
cd ..
python3 plot_all_results.py

echo "=== ALL DONE ==="
