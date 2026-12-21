# Rendered measurements

4.7.2-stable (official) Intel(R) Core(TM) i7-14700K NVIDIA GeForce RTX 4090 (1920, 1080) 1.0

Each value is the median across runs. Times are in milliseconds. The frame delta uses the zero-body run in the same mode. The director column covers the whole manager per physics tick. See [all samples](samples.csv) for counters and exact times.

| Scene | EHIS | Count | Runs | Mean | p95 | p99 | Δ p95 | Director | GPU | Min in frustum | Result |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| corridor | Off | 0 | 3 | 1.95 | 2.40 | 2.74 | 0.00 | 0.00 | 0.78 | 0 | Diagnostic |
| corridor | Off | 100 | 3 | 5.70 | 9.07 | 9.87 | 6.68 | 2.40 | 1.63 | 100 | Diagnostic |
| corridor | Off | 200 | 3 | 13.15 | 16.57 | 17.47 | 14.17 | 4.65 | 4.49 | 200 | Diagnostic |
| corridor | On | 0 | 3 | 2.03 | 2.52 | 3.29 | 0.00 | 0.00 | 0.79 | 0 | Diagnostic |
| corridor | On | 100 | 3 | 5.29 | 8.06 | 9.20 | 5.54 | 1.54 | 1.58 | 100 | Miss |
| corridor | On | 200 | 3 | 11.09 | 14.35 | 16.02 | 11.84 | 3.00 | 3.86 | 200 | Miss |
