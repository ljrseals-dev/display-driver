; fb.asm — linear framebuffer globals and primitives
BITS 64
default rel
%include "defs.inc"

section .data
global fb_base, fb_width, fb_height, fb_pitch, fb_bpp
fb_base:    dq 0
fb_width:   dd 0
fb_height:  dd 0
fb_pitch:   dd 0
fb_bpp:     dd 32

section .text
global fb_init
global fb_clear
global fb_put_pixel

; fb_init(base in rdi, width in esi, height in edx)
fb_init:
    mov     [rel fb_base], rdi
    mov     [rel fb_width], esi
    mov     [rel fb_height], edx
    mov     eax, esi
    shl     eax, 2                  ; pitch = width * 4
    mov     [rel fb_pitch], eax
    mov     dword [rel fb_bpp], 32
    ret

; fb_clear(color in edi)
fb_clear:
    push    rbx
    mov     rax, [rel fb_base]
    mov     ecx, [rel fb_height]
    mov     edx, [rel fb_pitch]
    shr     edx, 2                  ; pixels per row
.row:
    mov     ebx, edx
.col:
    mov     [rax], edi
    add     rax, 4
    dec     ebx
    jnz     .col
    dec     ecx
    jnz     .row
    pop     rbx
    ret

; fb_put_pixel(x in edi, y in esi, color in edx)
fb_put_pixel:
    mov     rax, [rel fb_base]
    mov     ecx, [rel fb_pitch]
    imul    ecx, esi
    add     rax, rcx
    mov     ecx, edi
    shl     ecx, 2
    add     rax, rcx
    mov     [rax], edx
    ret
