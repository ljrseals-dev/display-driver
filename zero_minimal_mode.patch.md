# zero: MINIMAL runtime resolution change (DRAFT, UNTESTED)
# Target: ljrseals-dev/zero, src/drivers.asm only. Written against the current main as read.
#
# DESIGN: pitch never changes. VIRT_WIDTH stays 1024 and stride stays 4096 (FB_STRIDE).
# Only XRES/YRES (the visible window) change. So:
#   - every FB_STRIDE-based row advance stays correct,
#   - sandbox page mapping (736 pages at LFB+32 rows) and the ABI stride stay valid,
#   - nothing in sandbox.asm / kernel.asm needs editing.
# What changes visually: the visible area shows the top-left XRES x YRES of the 1024x768 buffer.
# Content drawn outside that window (right of XRES or below YRES) is simply not displayed.
# Allowed modes: 640x480, 800x600, 1024x768 (all 32 bpp).
#
# KNOWN LIMITS: HUD bar, console and mouse clamp still assume 1024x768 coordinates, so at smaller
# modes some HUD/console text sits off-screen. Fixing that is the full patch (zero_display_mode.patch.md).
# Do NOT call fb_set_res while a Ring-3 app is running; kill the sandbox first (same as ESC).

--- a/src/drivers.asm
+++ b/src/drivers.asm
@@ global fb_init
 global fb_init
+global fb_set_res
 global fb_clear_app

@@ .program_bga:   (inside fb_init; leave the PCI scan above it untouched)
 .program_bga:
     mov     [rel g_lfb_phys], r12
@@ end of fb_init, just before "mov rax, r12 / pop r12 / pop rbx / ret"
     ; Clear app canvas to dark slate
     mov     edi, 0x0010141C
     call    fb_clear_app

     mov     rax, r12
     pop     r12
     pop     rbx
     ret
+
+; int fb_set_res(uint32 w in edi, uint32 h in esi)
+; 32bpp only; keeps VIRT_WIDTH=1024 / VIRT_HEIGHT=768 so stride stays FB_STRIDE.
+; eax = 0 on success, -1 if the mode is not one of the three allowed.
+; Clobbers: rax, rcx, rdx, rdi, rsi (all caller-saved in SysV). Preserves rbx, r12-r15.
+fb_set_res:
+    push    rbx
+    push    r12
+    mov     ebx, edi                    ; w
+    mov     r12d, esi                   ; h
+    cmp     ebx, 640
+    jne     .chk800
+    cmp     r12d, 480
+    je      .ok
+    jmp     .bad
+.chk800:
+    cmp     ebx, 800
+    jne     .chk1024
+    cmp     r12d, 600
+    je      .ok
+    jmp     .bad
+.chk1024:
+    cmp     ebx, 1024
+    jne     .bad
+    cmp     r12d, 768
+    jne     .bad
+.ok:
+    mov     di, VBE_DISPI_INDEX_ENABLE
+    mov     si, VBE_DISPI_DISABLED
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_XRES
+    mov     si, bx
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_YRES
+    mov     si, r12w
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_BPP
+    mov     si, FB_BPP
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_VIRT_WIDTH
+    mov     si, FB_WIDTH                ; stays 1024 -> stride stays 4096
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_VIRT_HEIGHT
+    mov     si, FB_HEIGHT               ; stays 768
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_X_OFFSET
+    xor     si, si
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_Y_OFFSET
+    xor     si, si
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_ENABLE
+    mov     si, VBE_DISPI_ENABLED | VBE_DISPI_LFB_ENABLED
+    call    bga_write
+    xor     eax, eax
+    jmp     .out
+.bad:
+    mov     eax, -1
+.out:
+    pop     r12
+    pop     rbx
+    ret

# --- Optional console hook (src/kernel.asm), pseudocode, adapt to zero's command parser ---
# On command "mode 640" | "mode 800" | "mode 1024":
#   1. kill sandbox if running (same path as the ESC handler)
#   2. edi,esi = 640,480 | 800,600 | 1024,768
#   3. call fb_set_res ; if eax != 0 print "bad mode"
#   4. call fb_console_clear ; redraw HUD ; print "mode set"

# --- How to test under QEMU ---
#   make && qemu-system-x86_64 ... -vga std ...   (command from the README)
#   at the zero-app> prompt run the new "mode 800" command; the QEMU window should resize/crop.
#   run "mode 1024" to return. If QEMU shows garbage, check that bga_write is reached with
#   the registers in the expected order (ENABLE=0 first, ENABLE=0x41 last).

# --- Notes ---
# - This reuses constants already in constants.inc (VBE_DISPI_*, FB_BPP, FB_WIDTH, FB_HEIGHT).
# - bga_write takes di=index, si=value and clobbers ax/dx only, which is why rbx/r12 are used to hold w/h.
# - FB_WIDTH/FB_HEIGHT are the 1024/768 defaults and are intentionally NOT changed.
# - Not assembled or run. If nasm complains about "mov si, bx", use "movzx esi, bx" / "movzx esi, r12w".
