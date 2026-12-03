# Optional Framebuffer Processing Service

Copyright (c) 2026 Lewis James Seals Jr.
SPDX-License-Identifier: MIT

**Recovered from:** `zero` commit `aecb11f86db5203fdcaadb403d18c65e45ddc9c5`
**Original branch:** `feature/runtime-display-mode`
**Status:** architecture proposal; not a verified implementation.

## Purpose

Provide an optional kernel-side presentation service so existing Ring-3
applications can continue drawing XRGB8888 pixels while the display hardware
uses a different supported pixel depth. The service is not required for the
existing 32-bpp direct-rendering path.

This proposal does not change the clean-room functional specification. Any
behavior not defined there remains a spec question and must be approved before
it is treated as a requirement.

## Proposed data path

1. Keep the application-facing pixel format fixed at XRGB8888.
2. Give Ring-3 applications a kernel-owned shadow framebuffer, not a direct
   mapping of the physical LFB, whenever conversion mode is active.
3. Keep the existing direct-LFB path available for 32-bpp mode if the
   framebuffer geometry and page-table mappings are valid.
4. At a documented presentation boundary, the kernel validates the active
   mode and converts the shadow buffer into the physical LFB format.
5. The conversion routine uses the active physical stride and dimensions;
   it must never use the existing compile-time 4096-byte stride for a mode
   whose physical stride differs.
6. A mode switch updates the physical mode, kernel framebuffer state, user
   mapping, and ABI geometry as one controlled transaction. On any failed
   stage, restore the previous mode and mappings before resuming the app.

## Resource and safety constraints

- Maximum shadow-buffer allocation must be derived from a separately approved
  maximum application geometry and checked for integer overflow.
- The service must reject dimensions or pixel formats that exceed the
  framebuffer memory reported by the device.
- Conversion must clip to the active width and height and use checked
  row-byte calculations.
- The kernel must not let Ring-3 code write the hardware LFB while conversion
  mode is active.
- The service must not run in a timer interrupt. It runs only at an explicit
  presentation boundary so an unbounded full-frame conversion cannot extend
  interrupt latency.
- Existing 160x120 rendering and scaling paths must be audited separately;
  they currently assume 32-bit physical pixels and fixed geometry.
- The optional service must be disabled by default until its mode, palette,
  mapping, and presentation contracts have passed the relevant verification
  gates.

## Pixel-format decisions still required

The current application ABI implies 32-bit pixels, but the functional spec
does not define the conversion contract for 8-bpp or 16-bpp output.

- 16-bpp proposal: RGB565 conversion from XRGB8888.
- 8-bpp proposal: deterministic RGB332 quantization, **only if** the display
  device's palette/DAC behavior is explicitly defined and programmed. No
  implicit reliance on a firmware or emulator default palette is permitted.
- 24-bpp remains unsupported unless explicitly added to the approved mode list.

These are proposals, not silently selected requirements.

## Integration points identified in the repository

- `src/constants.inc`: current fixed geometry, framebuffer ABI offsets,
  user framebuffer virtual address, and fixed page counts.
- `src/drivers.asm`: current Bochs VBE Dispi initialization and fixed-stride
  drawing, clearing, and blitting routines.
- `src/sandbox.asm`: current Ring-3 framebuffer page-table mappings and ABI
  publication.
- `src/kernel.asm`: shell command handling and app lifecycle/presentation
  boundaries.
- `src/frame160.asm`: separate 160x120 presentation path with fixed 32-bit
  scaling assumptions.

## Verification gates before enabling the service

1. Prove checked geometry/stride arithmetic and reject unsupported modes.
2. Build the NASM kernel after each source phase; record exact output.
3. Verify shadow-buffer isolation and page-table remapping.
4. Verify 32-to-16 conversion against known RGB test vectors.
5. Verify 32-to-8 conversion only after palette programming is specified.
6. Verify conversion bounds with edge pixels, odd widths, and maximum geometry.
7. Verify mode-switch rollback, including failed restoration behavior.
8. Verify app state preservation and mode-change notification.
9. Run the complete existing QEMU regression suite and record exact results.

## Explicit non-goals

- No temporary zoom-then-snap-back behavior.
- No third-party display-driver code.
- No app-facing pixel-format change in this proposal.
- No claim that this design has been built or run.

## Phase 1 implementation record

The original branch contained `src/display_mode.asm` and linked its exported
`fb_set_mode` entry point into the kernel image using the Makefile's
`-u fb_set_mode` linker root.

Return values: 0 success/same-mode; 1 unsupported mode; 2 failed request with
verified restoration; 3 failed request with unverified restoration; 4
unsupported Dispi revision (outside B0C2..B0C5).

Allow-list: 640x480x8, 1024x768x8, 640x480x16, and 1024x768x32 boot mode.
The source was committed but was **not assembled, linked, or run**.

The source module depends on Zero's `src/constants.inc` and is not a
standalone build target in this repository snapshot.
