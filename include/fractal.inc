; FractalKlein 125^N Core Layout (128 bytes per cell = 2 CPU cache lines)
; +0..+31   (32B): 8D Octonion Fano signature (8 x float32 = 1 YMM)
; +32..+39  (8B) : Cell global ID (uint64)
; +40..+47  (8B) : Sub-cluster base cell index (0 = leaf, >0 = index of first child of 125)
; +48..+55  (8B) : Payload / Vector pointer / Value (uint64)
; +56..+103 (48B): 6 Klein bottle neighbors (+X,-X,+Y,-Y,+Z,-Z) as global cell indices
; +104..+111(8B) : Parent cell index (uint64)
; +112..+127(16B): Depth (uint32), Flags (uint32), Reserved (8B)

%define CELL_SIZE       128
%define KLEIN_GRID      5
%define KLEIN_CELLS     125

; Arena Header (64 bytes at start of arena buffer):
; +0..+7   : Total capacity in cells (uint64)
; +8..+15  : Allocated cells count (uint64)
; +16..+23 : Max depth (uint64)
; +24..+63 : Reserved
%define ARENA_HDR_SIZE  64
