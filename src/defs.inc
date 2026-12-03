; ============================================================================
; defs.inc — constants for displaymode-kernel
; Every non-trivial value is cited in PROVENANCE.md
; ============================================================================

; --- Multiboot 1 (Multiboot Specification) ---
%define MB_HEADER_MAGIC     0x1BADB002
%define MB_HEADER_FLAGS     0x00000003          ; PAGE_ALIGN | MEMORY_INFO
%define MB_HEADER_CHECKSUM  (-(MB_HEADER_MAGIC + MB_HEADER_FLAGS))
%define MB_BOOTLOADER_MAGIC 0x2BADB002

; --- Serial COM1 (IBM PC standard) ---
%define COM1_PORT           0x3F8

; --- PS/2 keyboard controller i8042 ---
%define PS2_DATA            0x60
%define PS2_STATUS          0x64

; --- PCI configuration mechanism #1 ---
%define PCI_CONFIG_ADDRESS  0xCF8
%define PCI_CONFIG_DATA     0xCFC
%define PCI_VENDOR_BOCHS    0x1234
%define PCI_DEVICE_BOCHS    0x1111

; --- Bochs VBE Dispi interface ---
%define VBE_DISPI_IOPORT_INDEX  0x01CE
%define VBE_DISPI_IOPORT_DATA   0x01CF
%define VBE_DISPI_INDEX_ID      0
%define VBE_DISPI_INDEX_XRES    1
%define VBE_DISPI_INDEX_YRES    2
%define VBE_DISPI_INDEX_BPP     3
%define VBE_DISPI_INDEX_ENABLE  4
%define VBE_DISPI_DISABLED      0x00
%define VBE_DISPI_ENABLED       0x01
%define VBE_DISPI_LFB_ENABLED   0x40
%define VBE_DISPI_ENABLE_LFB    0x41   ; ENABLED | LFB_ENABLED

; --- Supported modes (32 bpp only) ---
%define MODE_COUNT          3
; width, height pairs stored in data

; --- Text grid ---
%define FONT_WIDTH          8
%define FONT_HEIGHT         16
