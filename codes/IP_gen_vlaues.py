import numpy as np
import scipy.signal as signal

# ── FIR Filter Spec ──
Fs = 10000
Fc = 1000
M  = 100

# ── Fixed-point config ──
BITS = 16
FRAC = 14   # Q2.14
SCALE = 2**FRAC

def float_to_int(x):
    val = int(np.round(x * SCALE))

    # saturation
    val = max(-(2**(BITS-1)), min(2**(BITS-1)-1, val))

    return val  # signed integer (this is what you want)

# ── Design filter ──
h_float = signal.firwin(M, Fc / (Fs / 2), window='hamming')

# write coefficients
with open('coefficients.txt', 'w') as f:
    f.write(','.join(str(float_to_int(v)) for v in h_float))

# ── Generate signals ──
freqs = [950, 1100, 2000]
duration = 0.05
t = np.arange(0, duration, 1 / Fs)

for freq in freqs:
    sig = np.sin(2 * np.pi * freq * t)

    # write input signal
    with open(f'signal_{freq}.txt', 'w') as f:
        f.write(','.join(str(float_to_int(v)) for v in sig))

    # filter output
    y = signal.lfilter(h_float, 1.0, sig)

    # write output
    with open(f'scipy_out_{freq}.txt', 'w') as f:
        f.write(','.join(str(float_to_int(v)) for v in y))

print("generate_values.py: done")