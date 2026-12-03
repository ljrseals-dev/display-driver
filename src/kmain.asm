; kmain.asm — kernel main
BITS 64
default rel
%include "defs.inc"

extern pci_find_dispi
extern dispi_set_mode
extern fb_init, fb_clear
extern serial_init, serial_write, serial_putc

section .data
msg_boot:   db "displaymode-kernel: boot OK", 10, 0
msg_lfb:    db "LFB base obtained", 10, 0
msg_mode:   db "mode set 800x600x32", 10, 0
msg_prompt: db 10, "dm> ", 0
msg_help:   db "commands: help | info | mode 640|800|1024 | clear", 10, 0
msg_info:   db "mode: 800x600x32 (fixed-pitch path)", 10, 0
msg_ok:     db "ok", 10, 0
msg_err:    db "error: unsupported or hardware reject", 10, 0
cur_w:      dd 800
cur_h:      dd 600

section .bss
line_buf:   resb 128

section .text
global kmain

kmain:
    call    serial_init
    lea     rsi, [rel msg_boot]
    call    serial_write

    ; Find Dispi LFB via PCI
    call    pci_find_dispi
    test    rax, rax
    jz      .no_lfb
    mov     rdi, rax                ; base
    mov     esi, 800
    mov     edx, 600
    call    fb_init
    lea     rsi, [rel msg_lfb]
    call    serial_write

    ; Set initial mode
    mov     edi, 800
    mov     esi, 600
    mov     edx, 32
    call    dispi_set_mode
    test    eax, eax
    jnz     .mode_fail
    mov     edi, 0x00101820         ; dark color
    call    fb_clear
    lea     rsi, [rel msg_mode]
    call    serial_write

.shell:
    lea     rsi, [rel msg_prompt]
    call    serial_write
    ; Very simple line reader (poll COM1)
    lea     rdi, [rel line_buf]
    mov     rcx, 0
.read:
    push    rdi
    push    rcx
    mov     di, 0x3F8+5
    call    inb_local
    test    al, 1
    jz      .read_wait
    mov     di, 0x3F8
    call    inb_local
    pop     rcx
    pop     rdi
    cmp     al, 13                  ; CR
    je      .got_line
    cmp     al, 10
    je      .got_line
    cmp     al, 8
    je      .read
    mov     [rdi], al
    inc     rdi
    inc     rcx
    cmp     rcx, 120
    jae     .got_line
    push    rdi
    push    rcx
    mov     dil, al
    call    serial_putc
    pop     rcx
    pop     rdi
    jmp     .read
.read_wait:
    pop     rcx
    pop     rdi
    pause
    jmp     .read

.got_line:
    mov     byte [rdi], 0
    ; echo newline
    mov     dil, 10
    call    serial_putc

    ; trivial command dispatch
    lea     rsi, [rel line_buf]
    cmp     byte [rsi], 0
    je      .shell

    ; "help"
    cmp     dword [rsi], 'help'
    je      .do_help
    ; "info"
    cmp     dword [rsi], 'info'
    je      .do_info
    ; "clear"
    cmp     dword [rsi], 'clea'
    je      .do_clear
    ; "mode "
    cmp     dword [rsi], 'mode'
    je      .do_mode
    jmp     .shell

.do_help:
    lea     rsi, [rel msg_help]
    call    serial_write
    jmp     .shell
.do_info:
    lea     rsi, [rel msg_info]
    call    serial_write
    jmp     .shell
.do_clear:
    mov     edi, 0x00101820
    call    fb_clear
    jmp     .shell
.do_mode:
    ; parse after "mode "
    add     rsi, 5
.skipsp:
    cmp     byte [rsi], ' '
    jne     .parse
    inc     rsi
    jmp     .skipsp
.parse:
    ; very simple: look for 640 / 800 / 1024
    cmp     word [rsi], '64'
    je      .m640
    cmp     word [rsi], '80'
    je      .m800
    cmp     word [rsi], '10'
    je      .m1024
    lea     rsi, [rel msg_err]
    call    serial_write
    jmp     .shell
.m640:
    mov     edi, 640
    mov     esi, 480
    jmp     .set
.m800:
    mov     edi, 800
    mov     esi, 600
    jmp     .set
.m1024:
    mov     edi, 1024
    mov     esi, 768
.set:
    mov     edx, 32
    push    rdi
    push    rsi
    call    dispi_set_mode
    pop     rsi
    pop     rdi
    test    eax, eax
    jnz     .set_fail
    mov     [rel cur_w], edi
    mov     [rel cur_h], esi
    call    fb_init                 ; update globals (base already set)
    mov     edi, 0x00101820
    call    fb_clear
    lea     rsi, [rel msg_ok]
    call    serial_write
    jmp     .shell
.set_fail:
    lea     rsi, [rel msg_err]
    call    serial_write
    jmp     .shell

.no_lfb:
.mode_fail:
    lea     rsi, [rel msg_err]
    call    serial_write
    jmp     .shell

inb_local:
    mov     dx, di
    in      al, dx
    ret
