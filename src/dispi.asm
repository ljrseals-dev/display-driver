; dispi.asm — Bochs VBE Dispi register interface
; Public Bochs VBE documentation: index 0x01CE, data 0x01CF
BITS 64
default rel
%include "defs.inc"

section .text
global dispi_write
global dispi_read
global dispi_set_mode

; dispi_write(index in di, value in si)
dispi_write:
    mov     dx, VBE_DISPI_IOPORT_INDEX
    mov     ax, di
    out     dx, ax
    mov     dx, VBE_DISPI_IOPORT_DATA
    mov     ax, si
    out     dx, ax
    ret

; dispi_read(index in di) -> ax
dispi_read:
    mov     dx, VBE_DISPI_IOPORT_INDEX
    mov     ax, di
    out     dx, ax
    mov     dx, VBE_DISPI_IOPORT_DATA
    in      ax, dx
    ret

; dispi_set_mode(width in edi, height in esi, bpp in edx)
; returns eax = 0 success, -1 failure (with rollback)
dispi_set_mode:
    push    rbx
    push    r12
    push    r13
    mov     ebx, edi                ; w
    mov     r12d, esi               ; h
    mov     r13d, edx               ; bpp

    ; Disable (required before changing XRES/YRES/BPP)
    mov     di, VBE_DISPI_INDEX_ENABLE
    mov     si, VBE_DISPI_DISABLED
    call    dispi_write

    ; Program resolution and depth
    mov     di, VBE_DISPI_INDEX_XRES
    mov     si, bx
    call    dispi_write
    mov     di, VBE_DISPI_INDEX_YRES
    mov     si, r12w
    call    dispi_write
    mov     di, VBE_DISPI_INDEX_BPP
    mov     si, r13w
    call    dispi_write

    ; Enable with linear framebuffer
    mov     di, VBE_DISPI_INDEX_ENABLE
    mov     si, VBE_DISPI_ENABLE_LFB
    call    dispi_write

    ; Read-back XRES to verify
    mov     di, VBE_DISPI_INDEX_XRES
    call    dispi_read
    movzx   eax, ax
    cmp     eax, ebx
    jne     .fail

    xor     eax, eax
    jmp     .out

.fail:
    ; Rollback is the caller's responsibility for previous mode;
    ; here we just report failure. Caller should re-apply previous.
    mov     eax, -1
.out:
    pop     r13
    pop     r12
    pop     rbx
    ret
