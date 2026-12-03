; util.asm — small helpers
BITS 64
default rel

section .text
global outb, inb, outw, inw
global serial_init, serial_putc, serial_write

outb:   ; port in di, val in sil
    mov     dx, di
    mov     al, sil
    out     dx, al
    ret
inb:    ; port in di -> al
    mov     dx, di
    in      al, dx
    ret
outw:   ; port in di, val in si
    mov     dx, di
    mov     ax, si
    out     dx, ax
    ret
inw:    ; port in di -> ax
    mov     dx, di
    in      ax, dx
    ret

; COM1 115200 8N1
serial_init:
    mov     di, 0x3F8+1
    xor     sil, sil
    call    outb                    ; disable interrupts
    mov     di, 0x3F8+3
    mov     sil, 0x80
    call    outb                    ; DLAB on
    mov     di, 0x3F8+0
    mov     sil, 0x01
    call    outb                    ; divisor low (115200)
    mov     di, 0x3F8+1
    xor     sil, sil
    call    outb
    mov     di, 0x3F8+3
    mov     sil, 0x03
    call    outb                    ; 8N1
    mov     di, 0x3F8+2
    mov     sil, 0xC7
    call    outb
    mov     di, 0x3F8+4
    mov     sil, 0x0B
    call    outb
    ret

serial_putc:                        ; char in dil
    push    rdi
.wait:
    mov     di, 0x3F8+5
    call    inb
    test    al, 0x20
    jz      .wait
    pop     rdi
    mov     dx, 0x3F8
    mov     al, dil
    out     dx, al
    ret

serial_write:                       ; rsi = cstr
.loop:
    mov     al, [rsi]
    test    al, al
    jz      .done
    mov     dil, al
    push    rsi
    call    serial_putc
    pop     rsi
    inc     rsi
    jmp     .loop
.done:
    ret
