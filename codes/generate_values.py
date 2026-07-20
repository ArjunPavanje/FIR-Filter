import numpy as np
import scipy.signal as signal
import pandas as pd

# ── FIR Filter Spec ──
Fs = 10000
Fc = 1000
M  = 100

# ── Design filter ──
h_float = signal.firwin(M, Fc / (Fs / 2), window='hamming')

# write floating point coefficients
with open('coefficients.csv', 'w') as f:
    for v in h_float:
        f.write(f"{v}\n")

# ── Generate 3 sine waves ──
freqs = [950, 1100, 2000]
duration = 0.05
t = np.arange(0, duration, 1 / Fs)

for freq in freqs:
    sig = np.sin(2 * np.pi * freq * t)

    # write floating point signal
    with open(f'signal_{freq}.csv', 'w') as f:
        for v in sig:
            f.write(f"{v}\n")

    # Scipy theoretical output
    y_scipy = signal.lfilter(h_float, 1.0, sig)
    pd.DataFrame({'y': y_scipy}).to_csv(f'scipy_out_{freq}.csv', index=False)

print("generate_values.py: done")