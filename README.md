# displaymode-kernel

Tiny bare-metal x86-64 NASM kernel that boots under QEMU, draws on a linear
framebuffer, and changes resolution at runtime with a `mode` command.

## Supported modes
- 640×480×32
- 800×600×32
- 1024×768×32

## Build & run
```
make
make run
```
Requires NASM, GNU ld, and qemu-system-x86_64.

At the `dm>` prompt:
```
help
info
mode 640
mode 800
mode 1024
clear
```

## Design notes
- Clean-room implementation from public Bochs VBE Dispi, PCI mechanism #1,
  Multiboot 1, and x86-64 manuals only.
- LFB address is discovered via PCI BAR0 (vendor 0x1234, device 0x1111).
- Mode switch sequence: disable → program XRES/YRES/BPP → enable 0x41 →
  read-back XRES. Failure returns an error.
- No temporary “zoom then snap back” feature.
- **Needs counsel review.**

## Limits
- QEMU `-vga std` only.
- 32 bpp only.
- Serial console primary; graphical text console is minimal.
- Original 8×16 font is a stub (expandable).

See PROVENANCE.md for every hardware constant and its public source.
