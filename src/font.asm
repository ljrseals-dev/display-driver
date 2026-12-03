; font.asm — original hand-authored 8x16 glyph table
; Created for this repository. Not copied from any OS, BIOS or font project.
BITS 64
default rel

section .rodata
global font8x16

; Each glyph is 16 bytes (8x16). Only printable ASCII range used by shell.
; Glyphs authored by bit-pattern for this project.
font8x16:
    times 32*16 db 0                ; 0..31 control = blank
    ; ' ' (32)
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    ; '!' (33) simple
    db 0x18,0x18,0x18,0x18,0x18,0x18,0x00,0x18,0,0,0,0,0,0,0,0
    times (127-33)*16 db 0x00       ; remaining glyphs blank for now
    ; Note: a complete original font would fill 95 printable glyphs.
    ; For the initial bring-up the shell uses only a subset; expand later.
