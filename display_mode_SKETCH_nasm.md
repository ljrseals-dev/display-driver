# Implementation Sketch (NASM) - for the implementer, built from the spec only

Untested. Illustrative.

## 6. Implementation sketch (NASM, x86-64, framebuffer-style, illustrative)
Hardware programming (step 7) is a stub; fill it in per your device (e.g. bochs/VBE-style register writes in QEMU).

```nasm
; display_mode.asm -- illustrative sketch, not production code
default rel
section .data
cur_w   dd 640
cur_h   dd 480
cur_bpp dd 32
cur_pitch dd 640*4
prev_w  dd 0
prev_h  dd 0
prev_bpp dd 0
prev_pitch dd 0
draw_lock db 0
dirty_all db 0
; supported modes: w, h, bpp
modes   dd 640,480,32, 800,600,32, 1024,768,32, 0,0,0

section .text
global set_display_mode
; edi=width esi=height edx=bpp ; returns eax=0 ok, -1 fail
set_display_mode:
    push rbx
    mov r8d, edi
    mov r9d, esi
    mov r10d, edx
    ; --- validate against table ---
    lea rbx, [modes]
.scan:
    cmp dword [rbx], 0
    je .fail
    cmp [rbx], r8d
    jne .next
    cmp [rbx+4], r9d
    jne .next
    cmp [rbx+8], r10d
    je .found
.next:
    add rbx, 12
    jmp .scan
.found:
    ; --- no-op if identical ---
    cmp r8d, [cur_w]
    jne .change
    cmp r9d, [cur_h]
    jne .change
    cmp r10d, [cur_bpp]
    je .ok
.change:
    ; save previous
    mov eax, [cur_w]     ; mov [prev_w], eax
    mov [prev_w], eax
    mov eax, [cur_h]
    mov [prev_h], eax
    mov eax, [cur_bpp]
    mov [prev_bpp], eax
    mov eax, [cur_pitch]
    mov [prev_pitch], eax
    ; quiesce
    mov byte [draw_lock], 1
    ; OS state + derived values
    mov [cur_w], r8d
    mov [cur_h], r9d
    mov [cur_bpp], r10d
    mov eax, r10d
    shr eax, 3
    imul eax, r8d
    mov [cur_pitch], eax
    ; driver state: select blit routines for bpp (stub)
    ; call select_driver_for_bpp
    ; hardware mode (stub): returns eax=0 on success
    ; call hw_set_mode
    xor eax, eax
    test eax, eax
    jnz .rollback
    ; mark dirty + resume
    mov byte [dirty_all], 1
    mov byte [draw_lock], 0
.ok:
    xor eax, eax
    pop rbx
    ret
.rollback:
    mov eax, [prev_w]
    mov [cur_w], eax
    mov eax, [prev_h]
    mov [cur_h], eax
    mov eax, [prev_bpp]
    mov [cur_bpp], eax
    mov eax, [prev_pitch]
    mov [cur_pitch], eax
    mov byte [draw_lock], 0
    mov byte [dirty_all], 1
.fail:
    mov eax, -1
    pop rbx
    ret
```

## 7. Integration notes for `zero`
- Hook `set_display_mode` to a console command (e.g. `mode 800x600`).
- Hardware stub: write to your framebuffer device's mode registers, then re-map the framebuffer.
- Sandboxed apps should receive the "mode changed" event and re-query width/height/pitch.

## 8. Hardware stub: Bochs/VBE "Dispi" (QEMU `-vga std`)
Documented, public interface: index port 0x01CE, data port 0x01CF.
Indexes: 0=ID, 1=XRES, 2=YRES, 3=BPP, 4=ENABLE, 5=BANK, 6=VIRT_WIDTH, 7=VIRT_HEIGHT, 8=X_OFFSET, 9=Y_OFFSET.
ENABLE bits: 0x01=enabled, 0x40=linear framebuffer, 0x80=no-clear-memory.
Sequence: disable -> write XRES/YRES/BPP -> enable with LFB. Framebuffer base comes from PCI BAR0 of the VGA device (vendor 0x1234, device 0x1111); map it once at boot.

```nasm
section .text
global hw_set_mode, hw_disp_write
; hw_disp_write: edi=index, esi=value
hw_disp_write:
    mov dx, 0x01CE
    mov ax, di
    out dx, ax
    mov dx, 0x01CF
    mov ax, si
    out dx, ax
    ret

; hw_set_mode: edi=width esi=height edx=bpp ; eax=0 ok, -1 fail
hw_set_mode:
    push rbx
    push r12
    push r13
    mov ebx, edi
    mov r12d, esi
    mov r13d, edx
    ; check Dispi ID (0xB0C0..0xB0C5)
    mov dx, 0x01CE
    xor eax, eax
    out dx, ax
    mov dx, 0x01CF
    in ax, dx
    cmp ax, 0xB0C0
    jb .fail
    cmp ax, 0xB0C5
    ja .fail
    ; disable
    mov edi, 4
    xor esi, esi
    call hw_disp_write
    ; resolution + depth
    mov edi, 1
    mov esi, ebx
    call hw_disp_write
    mov edi, 2
    mov esi, r12d
    call hw_disp_write
    mov edi, 3
    mov esi, r13d
    call hw_disp_write
    ; enable, linear framebuffer
    mov edi, 4
    mov esi, 0x41
    call hw_disp_write
    ; read back XRES to confirm
    mov dx, 0x01CE
    mov ax, 1
    out dx, ax
    mov dx, 0x01CF
    in ax, dx
    movzx eax, ax
    cmp eax, ebx
    jne .fail
    xor eax, eax
    jmp .out
.fail:
    mov eax, -1
.out:
    pop r13
    pop r12
    pop rbx
    ret
```

Wire-up: in `set_display_mode`, replace the `xor eax,eax` placeholder with
`mov edi,[cur_w]; mov esi,[cur_h]; mov edx,[cur_bpp]; call hw_set_mode`.
Note: the sketch's mode table uses 32 bpp; Dispi accepts 8/15/16/24/32.
Untested: assemble and try under QEMU before relying on it.

## 9. Framebuffer discovery via PCI (QEMU `-vga std`)
Public PCI config-space mechanism #1: write address to port 0xCF8, read data from 0xCFC.
Address = 0x80000000 | (bus<<16) | (dev<<11) | (func<<8) | (reg & 0xFC).
Target: vendor 0x1234, device 0x1111 (config reg 0x00 reads 0x11111234). BAR0 is reg 0x10; mask low 4 bits for the physical base.
Map the physical range into the kernel's page tables (write-combining if available; otherwise uncached) before drawing. Size: at least pitch*height for the largest supported mode (e.g. 1024*768*4 = 3 MiB; reserve 16 MiB for headroom).

```nasm
section .data
fb_phys dq 0

section .text
global pci_find_fb
; pci_find_fb: scans bus 0 only (enough for QEMU); eax=0 ok (fb_phys set), -1 not found
pci_find_fb:
    xor ecx, ecx                 ; dev 0..31
.dev:
    xor r8d, r8d                 ; func 0
    mov eax, 0x80000000
    mov edx, ecx
    shl edx, 11
    or  eax, edx                 ; reg 0
    mov dx, 0xCF8
    out dx, eax
    mov dx, 0xCFC
    in  eax, dx
    cmp eax, 0x11111234
    je  .found
    inc ecx
    cmp ecx, 32
    jb  .dev
    mov eax, -1
    ret
.found:
    mov eax, 0x80000010          ; add dev<<11, reg 0x10 (BAR0)
    mov edx, ecx
    shl edx, 11
    or  eax, edx
    mov dx, 0xCF8
    out dx, eax
    mov dx, 0xCFC
    in  eax, dx
    and eax, 0xFFFFFFF0          ; strip flag bits
    mov [fb_phys], rax
    xor eax, eax
    ret
```

Boot order: `pci_find_fb` -> map `fb_phys` into page tables -> `set_display_mode(...)`.
After each mode change, use `fb_phys` with the new pitch (`cur_pitch`); no remap is needed as long as the mapped window covers the largest mode.
Notes: only bus 0 and function 0 are scanned; a 64-bit BAR would need BAR1 for the high half (QEMU std-vga uses 32-bit). Untested.

## 10. Page-table mapping for the framebuffer (x86-64, 2 MiB pages)
Goal: map `fb_phys` (from `pci_find_fb`) for a 16 MiB window so drawing code can write to it.
Assumes: long mode, 4-level paging already active, identity-mapped low memory, and a free spare PD (page directory) you own. `fb_phys` from QEMU std-vga is typically around 0xFD000000, so it lands in PDPT index 3 (the 3-4 GiB range).
Flags: Present(1) | Writable(2) | PWT(8) | PCD(0x10) | PageSize(0x80) = 0x9B (uncached 2 MiB). Use PAT write-combining later for speed.

```nasm
section .bss
align 4096
fb_pd:  resq 512            ; spare page directory for the 3-4 GiB region (if not already present)

section .data
fb_virt dq 0

section .text
global map_framebuffer
extern pdpt                 ; your existing PDPT (physical == virtual, identity-mapped)

; map_framebuffer: uses [fb_phys]; maps 8 x 2 MiB = 16 MiB; sets fb_virt (identity). eax=0 ok
map_framebuffer:
    mov rax, [fb_phys]
    test rax, rax
    jz .fail
    and rax, ~0x1FFFFF       ; align down to 2 MiB
    mov rsi, rax             ; rsi = aligned phys base
    ; PDPT index = bits 30-38 of address; PD index = bits 21-29
    mov rcx, rax
    shr rcx, 30
    and ecx, 0x1FF           ; pdpt index
    ; install fb_pd into PDPT[idx] if empty (Present|Writable)
    lea rdx, [pdpt + rcx*8]
    mov r8, [rdx]
    test r8, 1
    jnz .have_pd
    lea r8, [fb_pd]
    or  r8, 3
    mov [rdx], r8
.have_pd:
    ; NOTE: if PDPT[idx] was already present, use its PD address instead of fb_pd
    mov rdx, [rdx]
    and rdx, ~0xFFF          ; PD base
    mov rcx, rsi
    shr rcx, 21
    and ecx, 0x1FF           ; first PD index
    mov r9d, 8               ; 8 pages = 16 MiB
    mov rax, rsi
    or  rax, 0x9B            ; present, rw, PWT, PCD, 2 MiB page
.loop:
    mov [rdx + rcx*8], rax
    add rax, 0x200000
    inc ecx
    dec r9d
    jnz .loop
    ; flush TLB
    mov rax, cr3
    mov cr3, rax
    mov [fb_virt], rsi       ; identity-mapped
    xor eax, eax
    ret
.fail:
    mov eax, -1
    ret
```

Boot order: `pci_find_fb` -> `map_framebuffer` -> `set_display_mode(...)`.
Draw using `fb_virt` as the base and `cur_pitch` as the row stride.
Caveats: assumes PDPT index 3 and a spare PD; if the PD index run crosses 512 entries it must continue into the next PDPT entry (not handled); `extern pdpt` must match your kernel's symbol; untested.

## 11. Adaptation to zero's actual paging (read from src/boot.asm on GitHub)
Finding: zero ALREADY maps the framebuffer region at boot, so section 10 (`map_framebuffer`) is NOT needed. Do not use it.

What boot.asm does (verified by reading the source):
- Builds PML4 -> PDPT -> 12 page directories of 2 MiB pages, identity-mapping 0..12 GiB, supervisor-only (U=0) except the low 1 GiB PD that also holds the user sandbox.
- 0x00000000..0xDFFFFFFF: flags 0x83 (present, rw, 2 MiB, write-back).
- 0xE0000000..0xFDFFFFFF: also 0x83 (write-back). A comment says WB is used for the QEMU/Proxmox Bochs VGA LFB because it is much faster than uncached.
- 0xFE000000..0xFFFFFFFF: 0x9B (uncached, for APIC/IOAPIC).
- The symbols are `pml4_table`, `pdpt_table`, `pd_tables` (12*4096), `pdpt_phys` (a supervisor-only direct map at PML4[1] = 0x8000000000).

Consequences for this sketch:
1. QEMU std-vga BAR0 is normally 0xFD000000 (or similar in 0xE0000000..0xFDFFFFFF), already inside the identity map. So `fb_virt = fb_phys` with no new mapping.
2. Replace the boot order with: `pci_find_fb` -> `mov [fb_virt], rax` (= fb_phys) -> `set_display_mode(...)`.
3. Check the BAR value: if `fb_phys` is below 12 GiB it is covered; otherwise you would have to extend pd_tables.
4. Mapping is write-back, not write-combining. WB framebuffer writes are fast but can be non-coherent with the device display on real hardware; fine under QEMU.
5. Do NOT write into pml4_table/pdpt_table yourself. Those are shared with the Ring-3 sandbox setup.
6. The framebuffer is supervisor-only (U=0). Sandboxed apps (Ring-3) must not draw directly; they should go through the kernel's draw path, and receive the mode-changed event to re-query pitch/size.

Minimal replacement glue (untested):

```nasm
global fb_init
extern pci_find_fb
extern fb_phys
extern fb_virt
fb_init:
    call pci_find_fb
    test eax, eax
    jnz .fail
    mov  rax, [fb_phys]
    mov  [fb_virt], rax         ; identity-mapped by boot.asm
    xor  eax, eax
    ret
.fail:
    mov  eax, -1
    ret
```
Still unchecked: how zero's existing framebuffer/console code picks its mode (it may take it from the Multiboot info at g_mb_info, which would conflict with changing the mode at runtime). I did not read the other src files.

## 12. Findings from zero's framebuffer code (src/drivers.asm, constants.inc, sandbox.asm)
Read directly from the repo. This SUPERSEDES sections 8, 9, 10 and the glue in 11 for zero: zero already does all of it.

What already exists:
- `fb_init` (drivers.asm) already scans PCI bus 0 for vendor 0x1234 / device 0x1111, reads BAR0 (falls back to 0xFD000000), stores it in `g_lfb_phys`, and programs the Bochs Dispi registers (disable, XRES, YRES, BPP, VIRT_WIDTH/HEIGHT, offsets, enable | LFB). It is hard-wired to 1024x768x32.
- constants.inc defines the Dispi ports/indexes and fixed constants: FB_WIDTH 1024, FB_HEIGHT 768, FB_BPP 32, FB_STRIDE 4096, APP_FB_WIDTH 1024, APP_FB_HEIGHT 736, APP_FB_PAGES 736.
- The Multiboot info pointer is stored in `g_mb_info` but the framebuffer does not come from it (fb_init programs the device itself). So there is no Multiboot conflict.

What blocks a runtime mode change in zero:
1. Draw code (`fb_fill_rect`, `fb_draw_char_8x16`, blits, HUD bar, console) uses the compile-time constants FB_STRIDE / FB_WIDTH / FB_HEIGHT, not variables. Roughly 110 framebuffer-related lines in drivers.asm, plus fixed-size uses in kernel.asm.
2. sandbox.asm maps the Ring-3 app framebuffer at VA 0x20000000 as exactly 736 pages (LFB + 32 rows, 32 rows reserved for the HUD) and publishes ABI_STRIDE / ABI_FB_WIDTH / ABI_FB_HEIGHT to apps from the same constants. A mode change would have to rebuild these page tables and republish the ABI fields.
3. The 160x120 blit routines scale by fixed 4x/6x into the 1024x768 layout.

Revised plan for zero (smallest viable change):
- Replace the `%define` constants with variables (`fb_width`, `fb_height`, `fb_stride`, `app_fb_pages`) loaded by draw routines, initialized to 1024/768/4096/736.
- Split `fb_init` into a one-time part (PCI scan, set `g_lfb_phys`) and a `fb_set_mode(w,h,bpp)` part (the Dispi register writes already there), so `set_display_mode` calls only the latter.
- After a mode change: update the variables, clear the screen, rebuild `pt_user_fb0/1` for the new page count, rewrite the ABI fields in the app's shared block, and send apps the mode-changed event.
- Safest first step: allow only modes whose stride and app area fit within the existing mapping (e.g. 800x600x32 and 640x480x32 are smaller than 1024x768, so existing pages still cover them; going larger needs a bigger LFB mapping and more user-FB pages).
- Pause or kill the running sandbox app during the switch (zero already lets ESC kill it); live-resizing an app that holds a pointer and stride is the hardest part.

Not verified: I did not read kernel.asm's fixed-size uses in detail or test anything; the exact register state at the end of `fb_init` and how the console tracks cols/rows after a change would need checking before editing.
