# Clean-Room Spec (NO CODE): Live Display-Mode Reset

Derived ONLY from the functional description in US 5,420,605 (claims + description). No existing driver or OS code was consulted. Verify patent/continuation status with counsel before commercial use.

## 1. Goal
Change screen resolution and/or color depth while the OS and open applications keep running (no exit/reload).

## 2. Requirements (functional)
R1. Accept a mode-change request at runtime (UI control, menu, hotkey, or app-launch hint).
R2. Update OS-level display state (width, height, pitch, bpp, and any size-derived values).
R3. Update display-driver state (mode tables, color-depth tables/pointers, active driver routines).
R4. Program the hardware to the new mode.
R5. Invalidate and repaint all visible content so running apps appear in the new mode.
R6. On app launch with a declared preferred mode: switch only if it differs from current; otherwise do nothing.
R7. On failure at any step, roll back to the previous mode.

## 3. State model
Fields: width, height, bits-per-pixel, pitch, framebuffer address. Keep `current`, `requested` and `previous` copies of this record.
Derived values (recompute on every change): pitch = width * bpp/8 (aligned), fb_size = pitch*height, clip rect = (0,0,width,height), any cached row-offset tables.

## 4. Sequence
1. Validate `requested` against the supported-mode list; reject if unsupported.
2. If `requested == current`, return (no-op).
3. Save `current` as `previous`.
4. Quiesce drawing (lock/disable rendering).
5. Update OS state (section 3 values).
6. Update driver state (select routine set for new bpp; swap function pointers).
7. Set hardware mode (device-specific).
8. Broadcast "mode changed" event to applications; mark whole screen dirty.
9. Resume drawing; repaint.
10. If 6 or 7 failed: restore `previous` and repaint.

## 5. Test cases
- 640x480x8 -> 1024x768x8 -> 640x480x16 round trips with an app running; app state survives.
- Switch to same mode: no flicker, no calls to hardware.
- Unsupported mode: rejected, screen unchanged.
- Forced hardware failure: rollback succeeds.
- App-launch hint: switches only when mode differs.


## Extra spec notes (hardware & framebuffer, behavioral only)
- Hardware mode-set must: disable output, program width/height/depth, re-enable, then read back width to confirm; report failure otherwise.
- The framebuffer base must be discovered from the display device at boot (bus enumeration), mapped once into the address space with a window covering the largest supported mode, and reused after mode changes.
- Pitch after any change = width * bytes-per-pixel; consumers must re-query it on the mode-changed event.
