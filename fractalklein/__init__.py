from array import array
import ctypes
import os
import platform

_ext = ".dylib" if platform.system() == "Darwin" else ".so"
_lib_path = os.path.join(os.path.dirname(__file__), f"libfractalklein{_ext}")
_lib = ctypes.CDLL(_lib_path)

_FLOAT_P = ctypes.POINTER(ctypes.c_float)

_lib.fk_arena_init.argtypes = [ctypes.c_void_p, ctypes.c_uint64]
_lib.fk_arena_init.restype = ctypes.c_int64

_lib.fk_subdivide_cell.argtypes = [ctypes.c_void_p, ctypes.c_uint64]
_lib.fk_subdivide_cell.restype = ctypes.c_int64

_lib.fk_route_fractal.argtypes = [ctypes.c_void_p, _FLOAT_P]
_lib.fk_route_fractal.restype = ctypes.c_uint64


def _as_float_ptr(buf: array) -> _FLOAT_P:
    addr, _ = buf.buffer_info()
    return ctypes.cast(addr, _FLOAT_P)


class FractalKleinArena:
    """125^N Fractal Klein Bottle Arena in x86-64 AVX2 Assembly."""

    def __init__(self, capacity_cells: int = 2_000_000):
        self.capacity = capacity_cells
        self.buf = (ctypes.c_uint8 * (64 + capacity_cells * 128))()
        self._ptr = ctypes.cast(self.buf, ctypes.c_void_p)
        res = _lib.fk_arena_init(self._ptr, capacity_cells)
        if res < 0:
            raise RuntimeError("Failed to initialize FractalKleinArena")

    @property
    def allocated_cells(self) -> int:
        return ctypes.c_uint64.from_address(ctypes.addressof(self.buf) + 8).value

    @property
    def max_depth(self) -> int:
        return ctypes.c_uint64.from_address(ctypes.addressof(self.buf) + 16).value

    def subdivide(self, cell_idx: int) -> int:
        base = _lib.fk_subdivide_cell(self._ptr, cell_idx)
        if base < 0:
            raise MemoryError("FractalKleinArena out of capacity")
        return int(base)

    def set_cell_signature(self, cell_idx: int, sig8: array):
        offset = 64 + cell_idx * 128
        ctypes.memmove(ctypes.addressof(self.buf) + offset, ctypes.cast(_as_float_ptr(sig8), ctypes.c_void_p), 32)

    def get_cell_depth(self, cell_idx: int) -> int:
        offset = 64 + cell_idx * 128 + 112
        return ctypes.c_uint32.from_address(ctypes.addressof(self.buf) + offset).value

    def route(self, query_sig8: array) -> int:
        return int(_lib.fk_route_fractal(self._ptr, _as_float_ptr(query_sig8)))
