%include "fractal.inc"

section .text
global fk_arena_init
global fk_subdivide_cell
global fk_route_fractal

%macro CALC_LOCAL_IDX 0
    mov     rax, r8
    imul    rax, 5
    add     rax, r9
    imul    rax, 5
    add     rax, r10
%endmacro

; -----------------------------------------------------------------------------
; Internal: init_cluster_at(void* cells_base [rdi], uint64_t base_idx [rsi], uint64_t parent_idx [rdx], uint32_t depth [ecx])
; Initializes 125 cells starting at global index base_idx with Klein bottle topology
; -----------------------------------------------------------------------------
init_cluster_at:
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    push    rbp

    mov     rbx, rdi                ; cells_base (after 64B header)
    mov     rbp, rsi                ; base_idx
    mov     r15, rdx                ; parent_idx
    mov     [rsp - 8], rcx          ; depth

    xor     r12, r12                ; x = 0..4
.lx:
    cmp     r12, 5
    jge     .done
    xor     r13, r13                ; y = 0..4
.ly:
    cmp     r13, 5
    jge     .nx
    xor     r14, r14                ; z = 0..4
.lz:
    cmp     r14, 5
    jge     .ny

    mov     r8, r12
    mov     r9, r13
    mov     r10, r14
    CALC_LOCAL_IDX
    add     rax, rbp                ; global cell ID
    mov     r11, rax
    shl     rax, 7                  ; * 128 bytes
    lea     rsi, [rbx + rax]        ; &cell[global_id]

    mov     [rsi + 32], r11         ; global ID
    mov     qword [rsi + 40], 0     ; sub_cluster = 0 (leaf)
    mov     [rsi + 104], r15        ; parent_idx
    mov     eax, [rsp - 8]
    mov     [rsi + 112], eax        ; depth

    ; +X (Mobius twist if x == 4)
    mov     r8, r12
    mov     r9, r13
    mov     r10, r14
    inc     r8
    cmp     r8, 5
    jl      .ok_px
    xor     r8, r8
    mov     r9, 4
    sub     r9, r13
.ok_px:
    CALC_LOCAL_IDX
    add     rax, rbp
    mov     [rsi + 56], rax

    ; -X (Mobius twist if x == 0)
    mov     r8, r12
    mov     r9, r13
    mov     r10, r14
    dec     r8
    jge     .ok_nx
    mov     r8, 4
    mov     r9, 4
    sub     r9, r13
.ok_nx:
    CALC_LOCAL_IDX
    add     rax, rbp
    mov     [rsi + 64], rax

    ; +Y
    mov     r8, r12
    mov     r9, r13
    mov     r10, r14
    inc     r9
    cmp     r9, 5
    jl      .ok_py
    xor     r9, r9
.ok_py:
    CALC_LOCAL_IDX
    add     rax, rbp
    mov     [rsi + 72], rax

    ; -Y
    mov     r8, r12
    mov     r9, r13
    mov     r10, r14
    dec     r9
    jge     .ok_ny
    mov     r9, 4
.ok_ny:
    CALC_LOCAL_IDX
    add     rax, rbp
    mov     [rsi + 80], rax

    ; +Z
    mov     r8, r12
    mov     r9, r13
    mov     r10, r14
    inc     r10
    cmp     r10, 5
    jl      .ok_pz
    xor     r10, r10
.ok_pz:
    CALC_LOCAL_IDX
    add     rax, rbp
    mov     [rsi + 88], rax

    ; -Z
    mov     r8, r12
    mov     r9, r13
    mov     r10, r14
    dec     r10
    jge     .ok_nz
    mov     r10, 4
.ok_nz:
    CALC_LOCAL_IDX
    add     rax, rbp
    mov     [rsi + 96], rax

    inc     r14
    jmp     .lz
.ny:
    inc     r13
    jmp     .ly
.nx:
    inc     r12
    jmp     .lx
.done:
    pop     rbp
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

; -----------------------------------------------------------------------------
; int64_t fk_arena_init(void* arena [rdi], uint64_t capacity_cells [rsi])
; Initializes arena header and root 5x5x5 cluster (indices 0..124)
; Returns 125 on success, -1 if capacity < 125
; -----------------------------------------------------------------------------
fk_arena_init:
    cmp     rsi, 125
    jl      .err

    mov     [rdi + 0], rsi          ; capacity_cells
    mov     qword [rdi + 8], 125    ; allocated = 125
    mov     qword [rdi + 16], 0     ; max_depth = 0

    add     rdi, ARENA_HDR_SIZE
    xor     rsi, rsi                ; base_idx = 0
    mov     rdx, -1                 ; parent_idx = -1 (root)
    xor     ecx, ecx                ; depth = 0
    call    init_cluster_at

    mov     rax, 125
    ret
.err:
    mov     rax, -1
    ret

; -----------------------------------------------------------------------------
; int64_t fk_subdivide_cell(void* arena [rdi], uint64_t cell_idx [rsi])
; Fractally expands cell_idx into 125 child cells in O(1) from bump arena.
; Returns child base_idx (>0) on success, or -1 if out of capacity.
; -----------------------------------------------------------------------------
fk_subdivide_cell:
    push    rbx
    push    r12
    push    r13

    mov     rbx, rdi                ; arena
    mov     r12, rsi                ; parent cell_idx

    ; Check if already subdivided
    lea     r13, [rbx + ARENA_HDR_SIZE]
    mov     rax, r12
    shl     rax, 7
    mov     rcx, [r13 + rax + 40]   ; existing sub_cluster
    test    rcx, rcx
    jnz     .already_sub

    ; Check arena capacity: allocated + 125 <= capacity
    mov     rax, [rbx + 8]          ; allocated
    mov     rdx, rax
    add     rdx, 125
    cmp     rdx, [rbx + 0]
    jg      .oom

    ; Bump allocate 125 cells
    mov     [rbx + 8], rdx          ; new allocated

    ; Link parent -> child base_idx
    mov     rcx, r12
    shl     rcx, 7
    mov     [r13 + rcx + 40], rax   ; cell[parent].sub_cluster = base_idx

    ; Child depth = parent.depth + 1
    mov     ecx, [r13 + rcx + 112]
    inc     ecx
    mov     edx, ecx
    cmp     rdx, [rbx + 16]
    jle     .no_depth_upd
    mov     [rbx + 16], rdx
.no_depth_upd:

    mov     rdi, r13                ; cells_base
    mov     rsi, rax                ; child base_idx
    mov     rdx, r12                ; parent_idx
    push    rax
    call    init_cluster_at
    pop     rax

    pop     r13
    pop     r12
    pop     rbx
    ret

.already_sub:
    mov     rax, rcx
    pop     r13
    pop     r12
    pop     rbx
    ret

.oom:
    mov     rax, -1
    pop     r13
    pop     r12
    pop     rbx
    ret

; -----------------------------------------------------------------------------
; uint64_t fk_route_fractal(const void* arena [rdi], const float* q_sig8 [rsi])
; Hierarchical greedy walk down the 125^N fractal Klein bottle tree using AVX2.
; Returns deepest matching leaf cell global ID in rax.
; -----------------------------------------------------------------------------
fk_route_fractal:
    vmovups     ymm0, [rsi]         ; query 8D octonion signature
    lea         r9, [rdi + ARENA_HDR_SIZE]
    xor         r10, r10            ; current cluster base_idx = 0

.level_loop:
    ; Start greedy walk at center of current 5x5x5 cluster: base_idx + 62
    lea         rax, [r10 + 62]

    ; Score at center
    mov         rcx, rax
    shl         rcx, 7
    vmovups     ymm1, [r9 + rcx]
    vmulps      ymm1, ymm1, ymm0
    vextractf128 xmm2, ymm1, 1
    vaddps      xmm1, xmm1, xmm2
    vhaddps     xmm1, xmm1, xmm1
    vhaddps     xmm1, xmm1, xmm1    ; xmm1 = best_score

    mov         r8, 12              ; max greedy hops per level

.hop_loop:
    dec         r8
    jl          .level_settled

    mov         rcx, rax
    shl         rcx, 7
    lea         r11, [r9 + rcx + 56]; 6 Klein neighbors
    xor         rdx, rdx            ; neighbor 0..5
    xor         ecx, ecx            ; improved = 0

.nb_loop:
    cmp         rdx, 6
    jge         .hop_end

    mov         rdi, [r11 + rdx*8]  ; neighbor global cell ID
    push        rcx
    mov         rcx, rdi
    shl         rcx, 7
    vmovups     ymm2, [r9 + rcx]
    pop         rcx

    vmulps      ymm2, ymm2, ymm0
    vextractf128 xmm3, ymm2, 1
    vaddps      xmm2, xmm2, xmm3
    vhaddps     xmm2, xmm2, xmm2
    vhaddps     xmm2, xmm2, xmm2    ; xmm2 = nb_score

    vucomiss    xmm2, xmm1
    jbe         .next_nb

    vmovss      xmm1, xmm2, xmm2
    mov         rax, rdi
    mov         ecx, 1

.next_nb:
    inc         rdx
    jmp         .nb_loop

.hop_end:
    test        ecx, ecx
    jz          .level_settled
    jmp         .hop_loop

.level_settled:
    ; Check if winning cell rax has a fractal sub_cluster
    mov         rcx, rax
    shl         rcx, 7
    mov         r10, [r9 + rcx + 40]
    test        r10, r10
    jnz         .level_loop         ; descend into 125 child cells!

vzeroupper
ret
