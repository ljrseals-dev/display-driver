# PROVENANCE — displaymode-kernel

Every non-trivial constant is listed with its public source.
No third-party driver or hobby-OS source was consulted.

| Constant | Value | Public document | Section / note |
|---|---|---|---|
| VBE_DISPI_IOPORT_INDEX | 0x01CE | Bochs VBE Extensions (OSDev / Bochs docs) | Index port |
| VBE_DISPI_IOPORT_DATA | 0x01CF | Bochs VBE Extensions | Data port |
| VBE_DISPI_INDEX_ID | 0 | Bochs VBE Extensions | Version probe |
| VBE_DISPI_INDEX_XRES | 1 | Bochs VBE Extensions | Width |
| VBE_DISPI_INDEX_YRES | 2 | Bochs VBE Extensions | Height |
| VBE_DISPI_INDEX_BPP | 3 | Bochs VBE Extensions | Bits per pixel |
| VBE_DISPI_INDEX_ENABLE | 4 | Bochs VBE Extensions | Enable register |
| VBE_DISPI_DISABLED | 0x00 | Bochs VBE Extensions | Must disable before changing XRES/YRES/BPP |
| VBE_DISPI_ENABLED | 0x01 | Bochs VBE Extensions | Enable bit |
| VBE_DISPI_LFB_ENABLED | 0x40 | Bochs VBE Extensions | Linear framebuffer bit |
| VBE_DISPI_ENABLE_LFB | 0x41 | Bochs VBE Extensions | ENABLED \| LFB_ENABLED |
| PCI_CONFIG_ADDRESS | 0xCF8 | PCI Local Bus Specification | Configuration mechanism #1 address port |
| PCI_CONFIG_DATA | 0xCFC | PCI Local Bus Specification | Configuration mechanism #1 data port |
| PCI_VENDOR_BOCHS | 0x1234 | QEMU / Bochs std VGA device ID | Vendor ID |
| PCI_DEVICE_BOCHS | 0x1111 | QEMU / Bochs std VGA device ID | Device ID |
| MB_HEADER_MAGIC | 0x1BADB002 | Multiboot 1 Specification | Header magic |
| MB_BOOTLOADER_MAGIC | 0x2BADB002 | Multiboot 1 Specification | EAX on entry |
| COM1_PORT | 0x3F8 | IBM PC serial port assignment | Debug / serial console |
| PS2_DATA | 0x60 | IBM PS/2 (i8042) controller | Data port |
| PS2_STATUS | 0x64 | IBM PS/2 (i8042) controller | Status / command port |

## Legal note
Feature concept is long-established. **Needs counsel review.**  
No temporary “zoom then snap back” magnifier is implemented (out of scope).
