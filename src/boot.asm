%include "defs.inc"
; boot.asm — Multiboot 1 header and 32-bit entry
; Multiboot Specification: magic 0x1BADB002, flags, checksum
; Entry: EAX = 0x2BADB002, EBX = multiboot info pointer
BITS 32

section .multiboot
align 4
    dd MB_HEADER_MAGIC
    dd MB_HEADER_FLAGS
    dd MB_HEADER_CHECKSUM

section .text
global _start
extern long_mode_start

_start:
    cli
    ; Verify Multiboot magic
    cmp     eax, MB_BOOTLOADER_MAGIC
    jne     .halt

    ; Set up a temporary stack
    mov     esp, stack_top

    ; Jump to long-mode transition
    jmp     long_mode_start

.halt:
    hlt
    jmp     .halt

section .bss
align 16
stack_bottom:
    resb 16384
stack_top:
