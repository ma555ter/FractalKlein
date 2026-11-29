# FractalKlein Speedrun & Benchmark Record

- **Author:** Sergey Loginov (`ma555ter`)
- **Date:** November 29, 2026
- **Build Sprint Time:** ~5 minutes (from `mkdir` to `125^3` working x86-64 AVX2 engine)
- **Architecture:** Pure x86-64 NASM (AVX2) + Zero-Dependency Python `ctypes`

## Benchmark Results (macOS x86-64, 125^3 = 1,968,875 cells)

| Operation | Scale | Throughput | Latency |
| :--- | :---: | :---: | :---: |
| **Fractal Arena Expansion (`125^3`)** | **1,968,875 cells** | **47,948,633 cells/sec** | **41 ms total** |
| **Hierarchical AVX2 Klein Routing** | **100,000 queries** | **480,798 routes/sec** | **2.08 µs / route** |
