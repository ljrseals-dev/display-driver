# zero: runtime display-mode change (DRAFT PATCH, UNTESTED, unified-diff style)
# Based on a read of src/drivers.asm, constants.inc, sandbox.asm at ljrseals-dev/zero (main).
# Scope: SAFE FIRST STEP. Only allow modes that FIT inside the existing 1024x768x32 LFB mapping
# (640x480, 800x600, 1024x768 at 32bpp). The sandbox app is killed during the switch.
# Not applied to the repo. Review every hunk against the current source before use.

## 1. src/constants.inc  -- keep the old names as DEFAULTS, add variable-backed names
-%define FB_WIDTH            1024
-%define FB_HEIGHT           768
-%define FB_STRIDE           4096
+%define FB_WIDTH_DEF        1024
+%define FB_HEIGHT_DEF       768
+%define FB_STRIDE_DEF       4096
+; Runtime variables (defined in drivers.asm .data): g_fb_w, g_fb_h, g_fb_stride, g_app_fb_h
+; Draw code must load these instead of using the %defines (see section 3).

## 2. src/drivers.asm  -- split fb_init into one-time init + fb_set_mode
 global fb_init
+global fb_set_mode
+global g_fb_w, g_fb_h, g_fb_stride, g_app_fb_h

 fb_init:
     ; ... existing PCI scan, stores r12 -> [g_lfb_phys] (unchanged) ...
 .program_bga:
     mov     [rel g_lfb_phys], r12
-    ; (inline Dispi programming of FB_WIDTH x FB_HEIGHT x FB_BPP)
+    mov     edi, FB_WIDTH_DEF
+    mov     esi, FB_HEIGHT_DEF
+    call    fb_set_mode              ; eax=0 ok
+    ; (console init + fb_clear_app stay as they are)

+; int fb_set_mode(uint32 w in edi, uint32 h in esi)   32bpp only. eax=0 ok, -1 unsupported
+; Constraint: stride*h must fit the 1024x768x32 mapping and h must exceed HUD_ROWS.
+fb_set_mode:
+    cmp     edi, 640
+    je      .ok_mode
+    cmp     edi, 800
+    je      .ok_mode
+    cmp     edi, 1024
+    jne     .bad
+.ok_mode:
+    cmp     esi, 480
+    jb      .bad
+    cmp     esi, 768
+    ja      .bad
+    push    rbx
+    mov     ebx, edi                 ; width
+    mov     r8d, esi                 ; height
+    ; write Dispi regs (same sequence fb_init used): disable, XRES, YRES, BPP=32,
+    ;   VIRT_WIDTH=w, VIRT_HEIGHT=h, X/Y_OFFSET=0, enable|LFB
+    mov     di, VBE_DISPI_INDEX_ENABLE
+    mov     si, VBE_DISPI_DISABLED
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_XRES
+    mov     si, bx
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_YRES
+    mov     si, r8w
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_BPP
+    mov     si, 32
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_VIRT_WIDTH
+    mov     si, bx
+    call    bga_write
+    mov     di, VBE_DISPI_INDEX_VIRT_HEIGHT
+    mov     si, r8w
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
+    ; publish new geometry
+    mov     [rel g_fb_w], ebx
+    mov     [rel g_fb_h], r8d
+    lea     eax, [rbx*4]
+    mov     [rel g_fb_stride], eax    ; stride = w*4 (tight, matches VIRT_WIDTH)
+    lea     eax, [r8 - HUD_ROWS]
+    mov     [rel g_app_fb_h], eax
+    xor     eax, eax
+    pop     rbx
+    ret
+.bad:
+    mov     eax, -1
+    ret
+
+section .data
+g_fb_w:       dd FB_WIDTH_DEF
+g_fb_h:       dd FB_HEIGHT_DEF
+g_fb_stride:  dd FB_STRIDE_DEF
+g_app_fb_h:   dd APP_FB_HEIGHT

## 3. src/drivers.asm  -- convert fixed-size uses to variables (mechanical; ~35 sites)
# Pattern A (row advance):    add rbx, FB_STRIDE          ->  mov eax,[rel g_fb_stride] / add rbx, rax
# Pattern B (pixel counts):   mov ecx, FB_WIDTH * 30      ->  mov ecx,[rel g_fb_w] / imul ecx, 30
# Pattern C (compares):       cmp r15d, FB_WIDTH - 12     ->  mov eax,[rel g_fb_w] / sub eax,12 / cmp r15d,eax
# Pattern D (mouse clamp):    cmp eax, APP_FB_WIDTH - 1   ->  use g_fb_w - 1 ; APP_FB_HEIGHT -> g_app_fb_h
# Sites (line numbers in current main): 315,338,347,401,410,446,491,492,553,557,586,591,600,
#   664,666,667,670,682,686,689,703,1265,1266,1395,1397,1414,1416 ; kernel.asm 774.
# Leave FB160_* alone: the 160x120 blits keep their fixed layout (see risks).

## 4. src/sandbox.asm -- rebuild app mapping + ABI after a mode change
+global sandbox_apply_mode
+; void sandbox_apply_mode(void): call ONLY while no Ring-3 app is running.
+sandbox_apply_mode:
+    ; (a) re-run the pt_user_fb0/pt_user_fb1 population (lines ~118-160) using
+    ;     pages = g_app_fb_h (one 4 KiB page per scanline only works when stride == 4096;
+    ;     for stride != 4096 recompute pages = ceil(g_fb_stride*g_app_fb_h / 4096)).
+    ; (b) rewrite ABI block (lines ~201-206):
+    ;       [rdi + ABI_STRIDE]    <- g_fb_stride
+    ;       [rdi + ABI_FB_WIDTH]  <- g_fb_w
+    ;       [rdi + ABI_FB_HEIGHT] <- g_app_fb_h
+    ; (c) invlpg each remapped VA in 0x20000000.. (or reload CR3).
+    ret
# RISK: at 640/800 wide the stride is not 4096, so "one page per scanline" breaks; either keep
# stride fixed at 4096 (set VIRT_WIDTH=1024 and only change XRES/YRES -- simplest) or rework the page math.

## 5. src/kernel.asm -- console command
# Add a "mode WxH" command: parse W,H -> kill sandbox (same path as ESC) -> call fb_set_mode
# -> fb_console_clear -> sandbox_apply_mode -> redraw HUD -> print result.

# SIMPLEST VARIANT (recommended first): keep VIRT_WIDTH=1024 and stride=4096 always; only change
# XRES/YRES via Dispi. Then pitch never changes, the app page mapping and ABI stay valid, and
# only the visible height changes (fewer scanlines shown). This avoids section 4 entirely.
