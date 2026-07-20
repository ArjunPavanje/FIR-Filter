import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
from pathlib import Path

# --- Configuration & Setup ---
BASE_DIR = Path(__file__).resolve().parent
OUTPUTS_DIR = BASE_DIR.parent / "outputs"
PLOTS_DIR = BASE_DIR.parent / "plots"
PLOTS_DIR.mkdir(exist_ok=True)

Fs = 10000
duration = 0.05
t = np.arange(0, duration, 1 / Fs)
SCALE = 2**14

FREQS = [950, 1100, 2000]
STRUCTS = ["direct", "optimized", "genvar"]
VERSIONS = ["nonpipelined", "pipelined"]

# olor Scheme 
COLOR_MAP = {
    "direct": "#1f77b4", # Blue
    "optimized": "#2ca02c", # Green
    "genvar": "#9467bd", # Purple
    "ip": "#d62728" # Red
}

# To read from CSV files 
def load_csv(filename, is_float=False):
    # Loads CSV data, automatically handling missing files and scaling
    file_path = OUTPUTS_DIR / filename
    if not file_path.exists():
        print(f"Warning: {file_path} not found.")
        return np.zeros(len(t))
    
    if is_float:
        return pd.read_csv(file_path)['y'].values
    
    # Handle integer/fixed-point verilog data
    df = pd.read_csv(file_path, header=None)
    data = pd.to_numeric(df.iloc[:, 0], errors='coerce').fillna(0).values
    return data.flatten() / SCALE

def plot_comparison(ref_data, sig_data, sig_label, filename, title, color, ls='--'):
    # Generates and saves a 3-subplot comparison figure
    fig, axes = plt.subplots(3, 1, figsize=(12, 10))
    fig.suptitle(title, fontsize=14, fontweight='bold')
    
    for ax, f in zip(axes, FREQS):
        ref = ref_data[f]
        sig = sig_data[f]
        
        # Ensure arrays match in length for safe plotting
        n = min(len(t), len(ref), len(sig))
        
        # Scipy Reference is kept a distinct Orange/Gold for contrast
        ax.plot(t[:n], ref[:n], label='Scipy Reference', lw=3, color='#ff7f0e', alpha=0.6)
        
        # Hardware signal uses the assigned color
        ax.plot(t[:n], sig[:n], label=sig_label, ls=ls, color=color, lw=1.5)
        
        ax.set_title(f'Frequency: {f} Hz')
        ax.set_xlabel('Time (s)')
        ax.set_ylabel('Amplitude')
        ax.legend(loc='upper right')
        ax.grid(True, linestyle=':', alpha=0.7)
    
    fig.tight_layout(rect=[0, 0.03, 1, 0.95])
    fig.savefig(PLOTS_DIR / filename, dpi=150)
    plt.close(fig)


# 1. Load Scipy Reference Data
scipy_data = {f: load_csv(f'scipy_out_{f}.csv', is_float=True) for f in FREQS}

# 2. Plot Custom Verilog vs Scipy
for ver in VERSIONS:
    for st in STRUCTS:
        vl_data = {}
        for f in FREQS:
            # Handle naming convention differences
            fname = f'verilog_{st}_out_{f}.csv' if ver == "nonpipelined" else f'verilog_{st}_pipelined_out_{f}.csv'
            vl_data[f] = load_csv(fname)
            
        title = f'Hardware Verification: Custom ({st.upper()}) [{ver.upper()}] vs Scipy'
        
        # Different line styles optionally distinguish pipelined vs non-pipelined, while color indicates structure
        line_style = '--' if ver == "nonpipelined" else '-'
        
        plot_comparison(
            ref_data=scipy_data, 
            sig_data=vl_data, 
            sig_label=f'Verilog {st.capitalize()} ({ver})', 
            filename=f'scipy_vs_{st}_{ver}.png', 
            title=title,
            color=COLOR_MAP[st],
            ls=line_style
        )

# 3. Plot Verilog IP vs Scipy
vl_ip_data = {f: load_csv(f'verilog_ip_out_{f}.txt') for f in FREQS}
plot_comparison(
    ref_data=scipy_data, 
    sig_data=vl_ip_data, 
    sig_label='Verilog IP', 
    filename='scipy_vs_ip.png', 
    title='Hardware Verification: Verilog IP vs Scipy',
    color=COLOR_MAP["ip"], 
    ls='-.'
)

print(f"Plots generated successfully and saved to {PLOTS_DIR}")