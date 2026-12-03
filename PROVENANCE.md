# Provenance

Copyright (c) 2026 Lewis James Seals Jr.
SPDX-License-Identifier: MIT

This document records the external hardware documentation consulted for the
runtime display-mode implementation.

## Permitted hardware references

1. **Bochs VBE / Dispi register interface**
   - OSDev Wiki, “Bochs VBE Extensions”
   - https://wiki.osdev.org/Bochs_VBE_Extensions
   - Used for the index/data I/O-port protocol, register indices, disable/program/
     enable sequence, and Dispi ID detection.

2. **Bochs/VGABIOS VBE Display API**
   - Bochs-EMU VGABIOS, `vgabios/vbe_display_api.txt`
   - https://github.com/bochs-emu/VGABIOS/blob/master/vgabios/vbe_display_api.txt
   - Used for documented Dispi interface revisions, supported BPP values, linear
     framebuffer enable flag, and the requirement to disable the interface before
     changing XRES/YRES/BPP, read-back verification, the B0C2 minimum needed
     for 16-bpp/LFB operation, and the documented 8-bpp indexed / 16-bpp
     RGB565 framebuffer layouts.

3. **PCI Local Bus Specification, Revision 3.0**
   - Publicly accessible copy, section 3.2.2.3.2, “Software Generation of
     Configuration Transactions”
   - https://0x04.net/~mwk/doc/pci/PCI%20Local%20Bus%20Specification%20Revision%203.0.pdf
   - Used for PCI Configuration Mechanism #1: CONFIG_ADDRESS at I/O port 0xCF8
     and CONFIG_DATA at I/O port 0xCFC.

## Clean-room statement

The implementer used only the clean-room functional specification, the
`ljrseals-dev/Zero` repository, and the public hardware references listed above.

No third-party display-driver source code was consulted, copied, or reproduced.
No patent text was consulted by the implementer. The patent-family provenance
and legal status are not assessed here; the pull request must carry the
“needs counsel review” notice supplied by the project owner.

The temporary “zoom then snap back” behavior is explicitly out of scope and
must not be implemented.
