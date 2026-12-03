# Architecture

See the master prompt diagrams for software layers, boot flow and
mode-change state machine. This kernel follows that design.

Modules:
- boot.asm / long.asm — Multiboot → long mode, identity map 0..4 GiB
- pci.asm — mechanism #1 scan, BAR0 for Dispi
- dispi.asm — register I/O, set_mode with verify
- fb.asm — LFB globals and clear/put_pixel
- font.asm — original glyph table (stub)
- util.asm — serial and port helpers
- kmain.asm — init + serial shell with mode command
