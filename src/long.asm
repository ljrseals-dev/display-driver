; long.asm — 32-bit to 64-bit long mode transition
; Intel SDM / AMD APM: CR4.PAE, EFER.LME, CR0.PG, 64-bit GDT
BITS 32

%include "defs.inc"

section .text
global long_mode_start
extern kmain

long_mode_start:
    ; Check CPUID long-mode support (CPUID 0x80000001, EDX bit 29)
    mov     eax, 0x80000000
    cpuid
    cmp     eax, 0x80000001
    jb      .no_lm
    mov     eax, 0x80000001
    cpuid
    test    edx, 1 << 29
    jz      .no_lm

    ; --- Build identity page tables (2 MiB pages, cover 0..4 GiB) ---
    ; PML4[0] -> PDPT
    mov     edi, pml4
    mov     eax, pdpt
    or      eax, 0x03               ; present + writable
    mov     [edi], eax

    ; PDPT[0..3] -> PD0..PD3 (each covers 1 GiB)
    mov     edi, pdpt
    mov     eax, pd0
    or      eax, 0x03
    mov     [edi], eax
    mov     eax, pd1
    or      eax, 0x03
    mov     [edi+8], eax
    mov     eax, pd2
    or      eax, 0x03
    mov     [edi+16], eax
    mov     eax, pd3
    or      eax, 0x03
    mov     [edi+24], eax

    ; Fill PD0..PD3 with 2 MiB pages (identity map)
    ; Each PD has 512 entries * 2 MiB = 1 GiB
    mov     edi, pd0
    xor     eax, eax
    or      eax, 0x83               ; present + writable + page-size (2 MiB)
    mov     ecx, 512*4              ; 4 GiB total
.fill_pd:
    mov     [edi], eax
    add     eax, 0x200000           ; next 2 MiB
    add     edi, 8
    loop    .fill_pd

    ; Load CR3
    mov     eax, pml4
    mov     cr3, eax

    ; Enable PAE (CR4 bit 5)
    mov     eax, cr4
    or      eax, 1 << 5
    mov     cr4, eax

    ; Enable long mode (EFER.LME bit 8)
    mov     ecx, 0xC0000080         ; IA32_EFER
    rdmsr
    or      eax, 1 << 8
    wrmsr

    ; Enable paging (CR0.PG bit 31)
    mov     eax, cr0
    or      eax, 1 << 31
    mov     cr0, eax

    ; Load 64-bit GDT and far jump
    lgdt    [gdt64_ptr]
    jmp     0x08:long_entry

.no_lm:
    hlt
    jmp     .no_lm

BITS 64
long_entry:
    mov     ax, 0x10
    mov     ds, ax
    mov     es, ax
    mov     ss, ax
    mov     fs, ax
    mov     gs, ax
    mov     rsp, stack64_top
    call    kmain
.hang:
    hlt
    jmp     .hang

section .data
align 16
gdt64:
    dq 0                            ; null
    dq 0x00AF9A000000FFFF           ; code 64-bit
    dq 0x00AF92000000FFFF           ; data 64-bit
gdt64_ptr:
    dw gdt64_end - gdt64 - 1
    dq gdt64
gdt64_end:

section .bss
align 4096
pml4:   resb 4096
pdpt:   resb 4096
pd0:    resb 4096
pd1:    resb 4096
pd2:    resb 4096
pd3:    resb 4096
align 16
stack64_bottom:
    resb 16384
stack64_top:
