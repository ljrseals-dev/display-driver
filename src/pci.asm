; pci.asm — PCI configuration mechanism #1
; Public PCI Local Bus Specification: ports 0xCF8 / 0xCFC
BITS 64
default rel
%include "defs.inc"

section .text
global pci_find_dispi

; pci_find_dispi: scan bus 0 for vendor 0x1234 device 0x1111
; returns rax = BAR0 physical address (bits 31:4), or 0 on failure
pci_find_dispi:
    push    rbx
    xor     ebx, ebx                ; device 0..31
.dev_loop:
    cmp     ebx, 32
    jae     .not_found

    ; Build config address: 0x80000000 | (bus<<16) | (dev<<11) | (func<<8) | reg
    mov     eax, 0x80000000
    mov     edx, ebx
    shl     edx, 11
    or      eax, edx                ; bus=0, func=0, reg=0

    mov     dx, PCI_CONFIG_ADDRESS
    out     dx, eax
    mov     dx, PCI_CONFIG_DATA
    in      eax, dx
    cmp     eax, (PCI_DEVICE_BOCHS << 16) | PCI_VENDOR_BOCHS
    je      .found

    inc     ebx
    jmp     .dev_loop

.found:
    ; Read BAR0 (reg 0x10)
    mov     eax, 0x80000000
    mov     edx, ebx
    shl     edx, 11
    or      eax, edx
    or      eax, 0x10               ; reg 0x10
    mov     dx, PCI_CONFIG_ADDRESS
    out     dx, eax
    mov     dx, PCI_CONFIG_DATA
    in      eax, dx
    and     eax, 0xFFFFFFF0         ; clear type bits
    mov     rax, rax                ; zero-extend
    pop     rbx
    ret

.not_found:
    xor     eax, eax
    pop     rbx
    ret
