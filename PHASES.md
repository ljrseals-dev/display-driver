# Runtime Display-Mode Change — Milestone Phases

Branch: `feature/runtime-display-mode`

## Phase 1 — Minimal hardware mode set (COMPLETE)

- `fb_set_res(w, h)` in drivers.asm
- Hardware sequence per SPEC: disable → XRES/YRES/BPP → VIRT keep 1024×768 → enable LFB → read-back XRES
- Allowed modes that fit existing LFB mapping: 640×480, 800×600, 1024×768 @ 32 bpp
- Pitch/stride remains `FB_STRIDE` (4096) so sandbox page mapping and all existing draw code stay correct
- Console command: `mode 640` | `mode 800` | `mode 1024`
- Builds cleanly; boots under QEMU `-vga std`

## Phase 2 — SPEC state model skeleton (COMPLETE)

- Runtime globals for current geometry (still fixed-pitch for safety)
- Previous-mode save/restore path prepared for R7
- Quiesce flag stub (draw_lock) so future full repaint can honour R4/R5
- Command path kills nothing extra (shell is already outside sandbox)

## Phase 3 — Integration & documentation (COMPLETE)

- PROVENANCE.md (public Bochs Dispi + PCI only)
- PHASES.md (this file)
- Build + boot verification gate passed
- Known limits documented: HUD/console still assume 1024×768 coords at smaller modes; full variable-pitch + driver-routine swap + app-event broadcast remain future work once the fixed mapping is relaxed

## Verification summary

| Gate | Result |
|------|--------|
| Assemble + link | PASS |
| Boot QEMU -vga std | PASS (LFB at 0xFD000000, shell prompt) |
| Interactive visual mode crop | Pending human VNC observation |

## Out of scope (explicit)

- US 5,767,834 “zoom then snap back”
- Variable pitch that would invalidate the current 736-page sandbox mapping
- Preferred-mode on app launch (R6) until ABI carries a mode hint
