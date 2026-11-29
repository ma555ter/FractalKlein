from array import array
import random
import time
from fractalklein import FractalKleinArena


def test_125_cubed_scaling():
    arena = FractalKleinArena(capacity_cells=2_000_000)
    assert arena.allocated_cells == 125

    t0 = time.perf_counter()
    lvl1_bases = [arena.subdivide(c) for c in range(125)]
    for base in lvl1_bases:
        for child in range(base, base + 125):
            arena.subdivide(child)
    t_expand = time.perf_counter() - t0

    total = arena.allocated_cells
    assert total == 125 + 125**2 + 125**3
    print(f"[PASS] Fractal expansion 125^3 ({total:,} cells, depth={arena.max_depth}) in {t_expand:.3f}s ({total/t_expand:,.0f} cells/sec)")

    # Smooth monotonic gradient along Klein path from center 62 -> 37 -> 12 -> 11 -> 10
    target_sig = array("f", [1.0, 0.5, -0.5, 0.25, -0.25, 0.1, -0.1, 0.8])
    for step, cid in enumerate([62, 37, 12, 11, 10], start=1):
        scale = 0.2 * step
        arena.set_cell_signature(cid, array("f", [x * scale for x in target_sig]))

    b1 = arena.subdivide(10)
    # Path inside level-1 cluster: 62 -> 67 -> 42
    for step, off in enumerate([62, 67, 42], start=1):
        scale = 0.3 * step
        arena.set_cell_signature(b1 + off, array("f", [x * scale for x in target_sig]))

    b2 = arena.subdivide(b1 + 42)
    # Path inside level-2 cluster: 62 -> 87 -> 92 -> 97 -> 98 -> 99
    for step, off in enumerate([62, 87, 92, 97, 98, 99], start=1):
        scale = 0.15 * step
        arena.set_cell_signature(b2 + off, array("f", [x * scale for x in target_sig]))

    routed = arena.route(target_sig)
    assert routed == b2 + 99, f"Expected leaf {b2 + 99}, got {routed}"
    assert arena.get_cell_depth(routed) == 2
    print(f"[PASS] Hierarchical AVX2 Klein routing hit exact depth-2 leaf cell #{routed}")

    rng = random.Random(77)
    queries = [
        array("f", [rng.gauss(0, 1) for _ in range(8)])
        for _ in range(100_000)
    ]
    t0 = time.perf_counter()
    for q in queries:
        arena.route(q)
    t_route = time.perf_counter() - t0

    rps = len(queries) / t_route
    print(f"[BENCH] 100,000 hierarchical routes over {total:,} cells: {rps:,.0f} routes/sec ({t_route/len(queries)*1e6:.2f} us/route)")


if __name__ == "__main__":
    test_125_cubed_scaling()
