# Rendered measurements

4.7.2-stable (official) Intel(R) Core(TM) i7-14700K NVIDIA GeForce RTX 4090 (1920, 1080) 1.0

Each value is the median across runs. Times are in milliseconds. The frame delta uses the zero-body run in the same mode. The director column covers the whole manager per physics tick. See [all samples](samples.csv) for counters and exact times.

| Scene | EHIS | Count | Runs | Mean | p95 | p99 | Δ p95 | Director | GPU | Min in frustum | Result |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| corridor | Off | 0 | 1 | 1.88 | 2.30 | 2.51 | 0.00 | 0.00 | 0.79 | 0 | Diagnostic |
| corridor | Off | 100 | 1 | 5.28 | 8.77 | 9.60 | 6.47 | 2.43 | 1.60 | 100 | Diagnostic |
| corridor | Off | 200 | 1 | 13.04 | 16.63 | 17.60 | 14.33 | 4.82 | 4.46 | 200 | Diagnostic |
| corridor | On | 0 | 1 | 1.99 | 2.43 | 2.80 | 0.00 | 0.00 | 0.79 | 0 | Diagnostic |
| corridor | On | 100 | 1 | 5.24 | 7.81 | 8.90 | 5.38 | 1.53 | 1.62 | 100 | Miss |
| corridor | On | 200 | 1 | 11.15 | 14.62 | 17.18 | 12.19 | 3.04 | 3.77 | 200 | Miss |
| field | On | 100 | 1 | 10.72 | 16.30 | 17.47 | — | 6.79 | 2.38 | 100 | Diagnostic |
