# FractalKlein — 125^N Fractal Klein Bottle Scaling Engine

[![x86-64 NASM Build & Test](https://github.com)](https://github.com)
![Architecture](https://shields.io)
![Assembler](https://shields.io)
![License](https://shields.io)

A zero-dependency, fractal memory arena and hierarchical routing engine written in pure **x86-64 assembly (NASM + AVX2)** based on recursively subdivided `5 × 5 × 5` (`125^N`) 3D Klein bottle clusters.

## Architecture

- **128-Byte Cache-Aligned Cell (`include/fractal.inc`)**: Every node spans 2 CPU cache lines with an 8D Octonion Fano signature (`1 YMM` register), `sub_cluster` fractal child pointer, `parent_idx`, and 6 precomputed 3D Klein bottle neighbors (`±X` with Möbius twist `y → 4 - y`, `±Y`, `±Z`).
- **O(1) Bump Arena Subdivision (`fk_subdivide_cell`)**: Expands any leaf cell into 125 child cells without runtime `malloc` overhead, scaling seamlessly to `125^3 = 1,953,125` cells (`1,968,875` total nodes).
- **Hierarchical AVX2 Klein Router (`fk_route_fractal`)**: Descends `N` fractal levels in `O(N)` hops using AVX2 dot-product routing.

## Quick Start

```bash
make
PYTHONPATH=. python3 tests/test_fractal.py
```

## Benchmark (macOS x86-64, 125^3 = 1,968,875 cells)

| Operation | Throughput | Latency |
| :--- | :---: | :---: |
| **Fractal Arena Expansion (`125^3`)** | **47,948,633 cells/sec** | **41 ms total** |
| **Hierarchical AVX2 Routing (1.97M cells)** | **480,798 routes/sec** | **2.08 µs / route** |


## Dedication

Dedicated to the memory of my grandfather, **Mikhail Vasilyevich Goryunov** (*Горюнов Михаил Васильевич*).

## License

Apache License 2.0
