import numpy as np
import pandas as pd
from PythonCodes.mul import FP_MUL
from PythonCodes.add import FP_ADD

A = 2
B = 14
SCALE = 2**B
WIDTH = A + B

def read_bin_csv(path):
    vals = []
    with open(path) as f:
        for line in f:
            v = int(line.strip(), 2)
            # Handle 2's complement sign extension
            if v & (1 << (WIDTH - 1)):
                v -= (1 << WIDTH)
            vals.append(v)
    return vals

def fir_direct(x, h):

    M = len(h)
    N = len(x)

    y = np.zeros(N, dtype=np.int64)

    for n in range(N):

        acc = 0

        for k in range(M):

            if n-k >= 0:

                prod = FP_MUL(x[n-k], h[k], A, B, A, B)

                acc = FP_ADD(acc, prod, A, B, A, B)

        y[n] = acc

    return y

h = read_bin_csv('coefficients.csv')

for freq in [950, 1100, 2000]:
    x = read_bin_csv(f'signal_{freq}.csv')
    y = fir_direct(x, h)
    
    # Write out as floats so it matches Scipy perfectly in your plot
    pd.DataFrame({'y': y / SCALE}).to_csv(f'python_direct_out_{freq}.csv', index=False)
    
print("python_fir_direct.py: done")