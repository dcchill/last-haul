# Rendered measurements

4.7.2-stable (official) Intel(R) Core(TM) i7-14700K NVIDIA GeForce RTX 4090 (1920, 1080) 1.0

Each value is the median across runs. Times are in milliseconds. The frame delta uses the zero-body run in the same mode. The director column covers the whole manager per physics tick. See [all samples](samples.csv) for counters and exact times.

| Scene | EHIS | Count | Runs | Mean | p95 | p99 | Δ p95 | Director | GPU | Min in frustum | Result |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| corridor | Off | 0 | 1 | 1.96 | 2.39 | 2.72 | 0.00 | 0.00 | 0.79 | 0 | Diagnostic |
| corridor | Off | 25 | 1 | 2.60 | 3.81 | 4.26 | 1.42 | 0.69 | 0.91 | 25 | Diagnostic |
| corridor | Off | 50 | 1 | 3.38 | 5.51 | 6.08 | 3.12 | 1.28 | 1.19 | 50 | Diagnostic |
| corridor | Off | 100 | 1 | 5.22 | 8.55 | 9.22 | 6.16 | 2.32 | 1.52 | 100 | Diagnostic |
| corridor | Off | 150 | 1 | 8.56 | 12.59 | 13.58 | 10.20 | 3.49 | 2.36 | 150 | Diagnostic |
| corridor | Off | 200 | 1 | 12.80 | 16.43 | 17.36 | 14.04 | 4.62 | 4.44 | 200 | Diagnostic |
| corridor | Off | 300 | 1 | 29.31 | 34.64 | 35.83 | 32.25 | 6.96 | 6.69 | 300 | Diagnostic |
| corridor | Off | 500 | 1 | 155.31 | 160.92 | 166.98 | 158.53 | 11.56 | 32.52 | 500 | Diagnostic |
| corridor | On | 0 | 1 | 2.21 | 2.72 | 3.02 | 0.00 | 0.00 | 0.79 | 0 | Diagnostic |
| corridor | On | 25 | 1 | 2.98 | 4.32 | 5.08 | 1.61 | 0.52 | 1.02 | 25 | Diagnostic |
| corridor | On | 50 | 1 | 3.73 | 5.72 | 6.28 | 3.01 | 0.89 | 1.12 | 50 | Diagnostic |
| corridor | On | 100 | 1 | 6.14 | 9.15 | 10.75 | 6.43 | 1.67 | 1.65 | 100 | Miss |
| corridor | On | 150 | 1 | 7.97 | 11.72 | 13.70 | 9.00 | 2.28 | 1.98 | 150 | Diagnostic |
| corridor | On | 200 | 1 | 12.55 | 15.58 | 17.03 | 12.87 | 3.14 | 4.30 | 200 | Miss |
| corridor | On | 300 | 1 | 20.60 | 28.95 | 34.59 | 26.23 | 4.36 | 7.22 | 300 | Diagnostic |
| corridor | On | 500 | 1 | 72.32 | 106.39 | 154.41 | 103.67 | 6.86 | 17.72 | 500 | Diagnostic |
