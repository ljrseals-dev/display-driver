# Spec Questions — Runtime Display-Mode Change

Copyright (c) 2026 Lewis James Seals Jr.
SPDX-License-Identifier: MIT

**Status: Phase 1 driver source recovered; live-switch integration remains gated.**

The original `display_mode_SPEC_nocode.md` is copied unchanged into this
repository. These questions do not modify its requirements; they identify
contracts that must be decided before later phases.

## Q1. 8-bpp palette and application pixel contract

The hardware specification describes 8-bpp as a 256-entry palette-indexed
mode and 16-bpp as 5:6:5 direct color. Zero's current Ring-3 framebuffer ABI
and drawing code use 32-bit XRGB8888 pixels. The optional processing-service
proposal preserves XRGB8888 for applications and converts at presentation.

**Decision needed:** Approve XRGB8888 as the permanent application/shadow
format, RGB565 conversion for 16-bpp output, and a specific 8-bpp palette
mapping. RGB332 is a possible deterministic mapping, but the palette entries
and DAC programming sequence must be defined; no default firmware/emulator
palette will be assumed. The current Phase 1 routine only changes hardware
mode and does not claim to render correct application colors in 8-bpp mode.

## Q2. Mode-change notification while an application is executing

The spec requires applications to remain running, preserve application state,
receive a mode-changed event, and re-query framebuffer geometry. Zero's current
Ring-3 ABI exposes framebuffer pointer, stride, width, height, input state, and
ticks, but no event field or syscall. Its app code can execute indefinitely
without yielding.

**Decision needed:** Approve a versioned ABI mode-generation/event field that
applications poll at a documented safe point, and define the required behavior
for an app that never polls. Deferring mode changes until app exit would not
satisfy the live-application requirement.

## Q3. App preferred-mode metadata

R6 requires an app-launch hint containing a declared preferred mode, but the
spec does not define where that declaration lives or its syntax. Zero's current
app-launch paths do not expose a standard display-mode metadata contract.

**Decision needed:** Define the preferred-mode metadata location and format,
and whether an unsupported preferred mode is ignored or reported as a launch
error.

## Q4. Failed rollback

R7 requires restoration of the previous mode if any step fails. Hardware can
reject the requested mode, and a second hardware operation to restore the old
mode can also fail. The spec does not define terminal behavior if rollback
cannot be verified.

**Decision needed:** Define the terminal behavior if rollback fails (for
example, fatal serial diagnostic plus disabling further display operations,
or another recovery policy).

## Q5. Supported-mode list and framebuffer memory limit

The Phase 1 hardware allow-list is limited to the three mode combinations in
the required round-trip test (640x480x8, 1024x768x8, 640x480x16), plus Zero's
existing 1024x768x32 boot mode. No other mode is accepted by the new primitive.
The spec does not say whether that is the complete initial supported-mode list
or only a minimum.

The existing framebuffer mapping covers the current maximum 1024x768x32
window, but the implementation has not yet verified the actual device VRAM
capacity through an approved, documented mechanism.

**Decision needed:** Confirm whether this exact initial allow-list is
acceptable, whether more modes are required, and how the implementation must
discover/reject a device whose available framebuffer memory is smaller than
the maximum supported mode.

---

No unanswered behavior is silently assumed by the later integration phases.
