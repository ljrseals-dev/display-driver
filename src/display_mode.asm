; ============================================================================
; src/display_mode.asm — Runtime Bochs VBE Dispi mode-set primitive
;
; Copyright (c) 2026 Lewis James Seals Jr.
; SPDX-License-Identifier: MIT
;
; Phase 1 only: validated hardware mode programming with read-back and
; best-effort rollback. This file does not yet switch live app mappings,
; convert pixels, broadcast events, or repaint applications.
; ============================================================================

bits 64
default rel

%include "constants.inc"

section .text
global fb_set_mode
global g_fb_mode_width
global g_fb_mode_height
global g_fb_mode_bpp
global g_fb_mode_pitch
global g_fb_mode_size

; uint32 fb_set_mode(uint32 width=edi, uint32 height=esi, uint32 bpp=edx)
;
; Return:
;   0 = success (including same-mode no-op; no hardware writes)
;   1 = unsupported mode
;   2 = requested mode failed; previous hardware mode restored and verified
;   3 = requested mode failed and previous mode could not be verified restored
;   4 = BGA revision does not support the required mode set
;
; Supported modes are the exact modes required by the original spec test:
;   640x480x8, 1024x768x8, 640x480x16, plus Zero's boot mode 1024x768x32.
;
; Caller must quiesce all drawing and serialize mode changes. The current
; kernel has no display lock / global render-quiesce contract yet.
fb_set_mode:
    pushfq
    cli
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15

    mov     r12d, edi                    ; requested width
    mov     r13d, esi                    ; requested height
    mov     r14d, edx                    ; requested bpp

    ; Explicit supported-mode allow-list. Do not accept arbitrary BGA modes.
    cmp     r12d, 640
    jne     .check_1024x768_8
    cmp     r13d, 480
    jne     .unsupported
    cmp     r14d, 8
    je      .mode_valid
    cmp     r14d, 16
    je      .mode_valid
    jmp     .unsupported

.check_1024x768_8:
    cmp     r12d, 1024
    jne     .unsupported
    cmp     r13d, 768
    jne     .unsupported
    cmp     r14d, 8
    je      .mode_valid
    cmp     r14d, 32
    jne     .unsupported

.mode_valid:
    ; A no-op must not flicker or touch hardware.
    cmp     r12d, [rel g_fb_mode_width]
    jne     .check_revision
    cmp     r13d, [rel g_fb_mode_height]
    jne     .check_revision
    cmp     r14d, [rel g_fb_mode_bpp]
    je      .success

.check_revision:
    ; B0C2 introduced 15/16/24/32-bpp and LFB support. The required test
    ; includes 16-bpp, so reject earlier revisions rather than guessing.
    mov     di, VBE_DISPI_INDEX_ID
    call    bga_read
    cmp     ax, 0xB0C2
    jb      .revision_fail
    cmp     ax, 0xB0C5
    ja      .revision_fail

    ; Program requested mode and verify XRES, YRES and BPP read back.
    mov     edi, r12d
    mov     esi, r13d
    mov     edx, r14d
    call    bga_program_mode
    test    eax, eax
    jz      .commit

    ; R7: if the requested mode fails, restore the saved previous mode.
    mov     edi, [rel g_fb_mode_width]
    mov     esi, [rel g_fb_mode_height]
    mov     edx, [rel g_fb_mode_bpp]
    call    bga_program_mode
    test    eax, eax
    jz      .rollback_ok

    mov     eax, 3                       ; rollback could not be verified
    jmp     .out

.rollback_ok:
    mov     eax, 2                       ; previous mode restored
    jmp     .out

.commit:
    mov     [rel g_fb_mode_width], r12d
    mov     [rel g_fb_mode_height], r13d
    mov     [rel g_fb_mode_bpp], r14d

    ; pitch = width * bytes-per-pixel; all approved widths are aligned.
    mov     eax, r14d
    shr     eax, 3
    imul    eax, r12d
    mov     [rel g_fb_mode_pitch], eax

    ; fb_size = pitch * height, computed in 64 bits.
    mov     eax, [rel g_fb_mode_pitch]
    imul    rax, r13
    mov     [rel g_fb_mode_size], rax

.success:
    xor     eax, eax
    jmp     .out

.unsupported:
    mov     eax, 1
    jmp     .out

.revision_fail:
    mov     eax, 4

.out:
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    popfq
    ret

; Internal: bga_program_mode(edi=width, esi=height, edx=bpp)
; Returns eax=0 only when all three programmed registers read back correctly.
; Leaves the physical LFB base unchanged. Hardware memory is cleared by the
; normal Dispi enable behavior; repaint is a later phase responsibility.
bga_program_mode:
    push    rbx
    push    r12
    push    r13
    push    r14

    mov     r12d, edi
    mov     r13d, esi
    mov     r14d, edx

    mov     di, VBE_DISPI_INDEX_ENABLE
    mov     si, VBE_DISPI_DISABLED
    call    bga_write

    mov     di, VBE_DISPI_INDEX_XRES
    mov     si, r12w
    call    bga_write

    mov     di, VBE_DISPI_INDEX_YRES
    mov     si, r13w
    call    bga_write

    mov     di, VBE_DISPI_INDEX_BPP
    mov     si, r14w
    call    bga_write

    mov     di, VBE_DISPI_INDEX_VIRT_WIDTH
    mov     si, r12w
    call    bga_write

    mov     di, VBE_DISPI_INDEX_VIRT_HEIGHT
    mov     si, r13w
    call    bga_write

    mov     di, VBE_DISPI_INDEX_X_OFFSET
    xor     si, si
    call    bga_write

    mov     di, VBE_DISPI_INDEX_Y_OFFSET
    xor     si, si
    call    bga_write

    mov     di, VBE_DISPI_INDEX_ENABLE
    mov     si, VBE_DISPI_ENABLED | VBE_DISPI_LFB_ENABLED
    call    bga_write

    ; Required hardware read-back verification.
    mov     di, VBE_DISPI_INDEX_XRES
    call    bga_read
    cmp     ax, r12w
    jne     .failed

    mov     di, VBE_DISPI_INDEX_YRES
    call    bga_read
    cmp     ax, r13w
    jne     .failed

    mov     di, VBE_DISPI_INDEX_BPP
    call    bga_read
    cmp     ax, r14w
    jne     .failed

    xor     eax, eax
    jmp     .done

.failed:
    mov     eax, 1

.done:
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

; uint16 bga_read(uint16 register in di) -> ax
bga_read:
    mov     dx, VBE_DISPI_IOPORT_INDEX
    mov     ax, di
    out     dx, ax
    mov     dx, VBE_DISPI_IOPORT_DATA
    in      ax, dx
    ret

; void bga_write(uint16 register in di, uint16 value in si)
bga_write:
    mov     dx, VBE_DISPI_IOPORT_INDEX
    mov     ax, di
    out     dx, ax
    mov     dx, VBE_DISPI_IOPORT_DATA
    mov     ax, si
    out     dx, ax
    ret

section .data
align 8
g_fb_mode_width:    dd 1024
g_fb_mode_height:   dd 768
g_fb_mode_bpp:      dd 32
g_fb_mode_pitch:    dd 4096
g_fb_mode_size:     dq 3145728

section .note.GNU-stack noalloc noexec nowrite progbits
