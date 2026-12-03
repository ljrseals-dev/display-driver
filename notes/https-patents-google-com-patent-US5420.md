# https://patents.google.com/patent/US5420

> Exported Dec 2, 2026 8:16 PM · 38 messages

---

## You

https://patents.google.com/patent/US5420605A/en

---

## Quick

I'll pull up that patent page.

**US 5,420,605: "Method of resetting a computer video display mode"**

- **Inventors:** Scott D. Vouri and Paul J. Higgins
- **Original assignee:** Binar Graphics Inc. It was later assigned to Trepton Research Group and then to Altera Corp.
- **Filed:** Feb 26, 1993. **Granted:** May 30, 1995.
- **Status:** Expired. Google estimates expiration around 2013, though it notes that status is an assumption, not a legal conclusion.
- **Classification:** G09G5, display control circuits.

**What it covers:** A way to change a computer's screen resolution or color depth while the operating system and open applications keep running, with no restart or exit required. The patent's examples are that a word processor works fine at low resolution and few colors, while a spreadsheet or imaging software benefits from higher resolution or color depth. The method takes a user request to change the display mode and applies it on the fly.

**Related patents:** It spawned continuations US 5,648,795 and US 5,767,834.

I can't reproduce the page verbatim. I can pull the claims or full description, or explain how it relates to later display-mode switching, if you'd like.

_Tools: Fetching patents.google.com (Completed)_

---

## You

Can you please use ljrseals-dev/zero to clean room the circuit G09G5

---

## Quick

I'll start by checking what ljrseals-dev/zero is.

I looked at the repo, and I can't run it from here or write the clean-room implementation in this turn. Here's what I found and what I need from you.

**What `zero` is:** a bare-metal x86-64 NASM OS that boots a 2.5B LLM and generates assembly apps at runtime. It needs QEMU/KVM, AVX2 CPU support, and a 2.5 GB weights file, so it can't run in my environment or on your phone.

**Clean-roomming G09G5:** G09G5 is a patent classification, not a circuit, so there's nothing in it to clone directly. I assume you mean a clean-room implementation of US 5,420,605, changing display mode (resolution and color depth) while the OS and apps keep running. A real clean-room process also matters here. The spec writer should work from the patent's functional description only, and the implementer should never see any existing driver code. Patent claims can also apply independently of copyright, though this one looks expired.

_Tools: Fetching github.com (Completed), Searching knowledge graph (Completed)_

---

## You

<decision_response>How should I proceed?: Pull the full patent text first</decision_response>

---

## Quick

I'll fetch the full patent text, including the claims and description.

Full text retrieved. Reading the claims and the core of the description.

I've read the full text of US 5,420,605, so you have what you need to scope the clean-room work. It has 14 claims, and claims 1, 13 and 14 are the independent ones.

**What claim 1 requires**
1. Receive a user request to change display mode while an application is open.
2. Set the OS display variables for the new mode.
3. Set the display driver variables for the new mode.
4. Set the hardware mode.
5. Refresh the screen so the open application is shown in the new mode, without exiting it.

**How the dependent claims narrow it**
- **Mode type (claims 2, 3, 11, 12):** the change is a new resolution or color depth. For color depth, a driver library is loaded and pointers in the driver's color-depth table are swapped.
- **Triggers (claims 4–8, 14):** an icon, a toolbar or program-manager icon, a menu, or launching an app that has its own preferred mode. The app-launch trigger is skipped when the app has no preferred mode or already matches the current one.
- **OS variables (claims 9–10):** find the relevant data segment, search it for display variables, and rewrite them, including screen-size-dependent ones.
- **Claims 13–14:** the same method specialized to Windows and to windowing environments.

**Background:** the patent says that in 1993 Windows, changing resolution or color depth meant exiting apps and Windows and loading a different driver in DOS.

**Clean-room approach**
- The spec team works only from the claim language and functional description above.
- The implementers work only from that spec and never see any existing driver or OS code.
- **Claim risk:** the patent shows as expired, but that is only Google's assumption. Its continuations US 5,648,795 and US 5,767,834 may have different expiry dates, and a patent attorney should confirm before any commercial use.
- **Fit with zero:** the patent is built around Windows and DOS-era drivers. A bare-metal OS like zero would need a mode-set path in its own framebuffer code instead.

_Tools: Running code (Completed), Running code (Completed), Running code (Completed)_

---

## You

<decision_response>What should I do next?: Spec plus implementation sketch</decision_response>

---

## Quick

I'll write the spec and a NASM sketch as one file you can open on desktop.

The spec and NASM sketch are written: 



**What's in it**
- **Requirements:** seven functional requirements covering request intake, OS state, driver state, hardware mode, repaint, the app-launch rule and rollback.
- **State model and sequence:** a ten-step sequence from validation through repaint, with rollback on failure.
- **Test cases:** round-trip mode switches, a same-mode no-op, an unsupported mode, and a forced hardware failure.
- **NASM sketch:** `set_display_mode(width, height, bpp)` validates the mode, saves the previous one, recomputes the pitch, flags a full repaint and rolls back on failure.
- **zero integration notes:** how to hook it up to a console command.

**Caveats**
- **Stubs:** the driver-routine selection and the hardware mode-set (`hw_set_mode`) are stubs. Those depend on your framebuffer device, such as a Bochs/VBE-style register write under QEMU.
- **Untested:** I haven't assembled or run the NASM, so treat it as a starting point.
- **Clean-room limits:** it uses only the patent's functional description and no existing driver code. Because I read the patent and wrote the sketch in one pass, a strict clean-room process would have a separate person implement from the spec.
- **Patent status:** Google lists the patent as expired, but have counsel confirm that and check the two continuations before any commercial use.

_Tools: Writing file (Completed)_

---

## You

<decision_response>What should I do next?: Write the clean-room spec document</decision_response>

---

## Quick

You've picked the spec document again, and that file is already written. It's the first half of 

, with the requirements, state model, ten-step sequence and test cases.

That file also has the NASM sketch from your previous choice. If you want a spec with no code in it, I can split it into two files so the spec stays clean for a separate implementer. That split is closer to a true clean-room process, because the implementer works only from the spec.

---

## You

<decision_response>What next?: Fill in the hardware stub</decision_response>

---

## Quick

I'll add a Bochs/VBE (VBE Dispi) hardware stub to the file.

The Bochs/VBE hardware stub is now section 8 of 

. I haven't assembled or run it, so test it under QEMU before relying on it.

- **`hw_disp_write`:** writes a register index to port 0x01CE and its value to 0x01CF.
- **`hw_set_mode`:** checks the Dispi ID, disables the display, sets width, height and depth, and re-enables it with a linear framebuffer. It then reads the width back to confirm and returns 0 on success or -1 on failure.
- **Wire-up:** swap the placeholder in `set_display_mode` for a call to `hw_set_mode`. The exact lines are in the file.
- **Framebuffer base:** it comes from PCI BAR0 of the VGA device (vendor 0x1234, device 0x1111) and has to be mapped once at boot. I didn't write that part.

_Tools: Run python with write (Completed)_

---

## You

<decision_response>What next?: Pull the continuation patents</decision_response>

---

## Quick

I'll fetch both continuations.

I pulled both continuations. All three patents in the family have the same filing priority of Feb 26, 1993.

| Patent | Granted | Claims | Google status |
|---|---|---|---|
| US 5,420,605 | May 1995 | 14 | Expired |
| US 5,648,795 | Jul 1997 | 58 | Expired |
| US 5,767,834 | Jun 1998 | 2 | Expired |

**US 5,648,795** (58 claims) covers the same core idea as the original, but claims it as apparatus and software rather than a method. Claim 1 is a "screen display mode changer" with means for four things: setting OS display variables, setting driver variables, setting the hardware mode, and refreshing the screen. Several claims are tied to Windows-specific structure, such as the USER and GDI data segments. I read only claims 1 to 3, so the other 55 are unreviewed.

**US 5,767,834** (2 claims) is a different feature: a temporary zoom. The user requests a temporary resolution change, and the hardware mode changes without touching the OS or driver size variables. The screen origin is set from the user's chosen position or the cursor, and a later click or other clearing input restores the original resolution and origin.

**What this means for the clean-room work**
- **Design:** the sketch I wrote does a permanent mode change and doesn't include the temporary zoom, so it stays clear of US 5,767,834's claims. Anything like "zoom while held, then snap back" would fall under that patent's claim language.
- **Status:** all three show as expired, and 1993 filings would have run out by about 2013. That is Google's assumption, not a legal conclusion. For commercial use, have a patent attorney confirm.

_Tools: Running code (Completed)_

---

## You

<decision_response>What would you like?: Fill in the hardware stub</decision_response>

---

## Quick

The hardware stub is already in the file. I added it a couple of turns ago as section 8 of 

. It covers the Bochs/VBE register writes (ports 0x01CE and 0x01CF) and `hw_set_mode`, and I haven't assembled or run it.

The piece still missing is the framebuffer mapping, which finds the VGA device on the PCI bus and maps its memory so the OS can draw to it. Without it, the mode switch works but nothing can be drawn.

---

## You

<decision_response>What next?: Add the framebuffer mapping</decision_response>

---

## Quick

I'll append a PCI scan and framebuffer mapping section.

I added the framebuffer mapping as section 9 of 

. I haven't assembled or run it.

- **`pci_find_fb`:** scans PCI bus 0 for the QEMU standard VGA device (vendor 0x1234, device 0x1111), reads BAR0 and stores the physical framebuffer address in `fb_phys`. It returns 0 on success and -1 if the device isn't found.
- **Mapping:** you still need to map that address into your page tables before drawing. The section suggests reserving 16 MiB, which covers the largest mode in the table (1024×768×32 is about 3 MiB).
- **Boot order:** run `pci_find_fb`, map the framebuffer, then call `set_display_mode`.
- **Limits:** it checks only bus 0 and function 0, and it assumes a 32-bit BAR. That is what QEMU's standard VGA uses, but real hardware could differ.

_Tools: Run python with write (Completed)_

---

## You

<decision_response>What next?: Split spec and sketch</decision_response>

---

## Quick

I'll split the file into a code-free spec and a separate sketch file.

The spec still contains a code fence from section 3. I'll check it.

I split it into two files:

- **Spec, no code:** 

 has the goal, requirements, state model, sequence and test cases. I also added plain-language notes on the hardware mode-set and framebuffer discovery, and replaced the one struct snippet with a description.
- **NASM sketch:** 

 has the mode-set routine, the Bochs/VBE register stub and the PCI framebuffer scan, all untested.

I wrote both halves myself, so this isn't a true clean room. For a defensible one, someone who hasn't seen the patent or this sketch should implement from the spec file alone. The original combined file is still in the same folder.

_Tools: Run python with write (Completed), Run python with write (Completed)_

---

## You

<decision_response>What next?: Add page-table mapping</decision_response>

---

## Quick

I'll add a page-table mapping section to the sketch file.

I added the page-table mapping as section 10 of 

. I haven't assembled or run it.

- **`map_framebuffer`:** takes the address from `pci_find_fb` and maps 16 MiB of it using eight 2 MiB pages, marked present, writable and uncached. It then flushes the TLB and stores the base in `fb_virt`.
- **Boot order:** run `pci_find_fb`, then `map_framebuffer`, then `set_display_mode`. After that, draw using `fb_virt` and `cur_pitch`.
- **Assumptions:** the page-table setup is the most kernel-specific part of the sketch. It assumes 4-level paging with low memory identity-mapped, and that `pdpt` matches your kernel's symbol name. I haven't read zero's page-table code, so these may not match.
- **Gaps:** it doesn't handle the 8-page run crossing into the next PDPT entry. The uncached mapping is slow for drawing, so you'd likely switch to write-combining later.

_Tools: Run python with write (Completed)_

---

## You

<decision_response>What next?: Match zero's paging code</decision_response>

---

## Quick

I'll check how zero sets up paging by searching its source through the GitHub API.

The listing works. I'll read `boot.asm`, where paging is most likely set up, and check which other files touch page tables or the framebuffer.

That's enough to see zero's design. I'll read the page-table section in full and check the PDE flags.

This is the key finding, and it removes the need for my mapping code. I'll add a note to the sketch file.

I read zero's `src/boot.asm` and added what I found as section 11 of 

. The page-table code in section 10 isn't needed, so don't use it.

**What zero already does**
- It identity-maps the first 12 GiB at boot with 2 MiB pages, and the QEMU framebuffer normally falls inside that.
- The 0xE0000000–0xFDFFFFFF range is mapped write-back. A comment in the source says that is for speed with the Bochs VGA framebuffer.
- Everything is supervisor-only except the low 1 GiB, which also holds the Ring-3 sandbox. Apps in the sandbox can't write to the framebuffer directly.

**What changes in the sketch**
- Boot order becomes `pci_find_fb`, then set `fb_virt = fb_phys`, then `set_display_mode`.
- I added a short `fb_init` glue routine for that, also untested.
- You shouldn't modify zero's `pml4_table` or `pdpt_table` yourself, since the sandbox setup shares them.

**Still unchecked:** I didn't read zero's other source files. If its console or draw code takes its resolution from the Multiboot info, that could conflict with changing mode at runtime. That is the next thing to check.

_Tools: Running code (Completed), Running code (Completed), Running code (Completed), Run python with write (Completed)_

---

## You

<decision_response>What next?: Check zero's framebuffer code</decision_response>

---

## Quick

I'll list zero's source files and search them for framebuffer and Multiboot handling.

The fetches worked, but the sandbox blocks `pickle`. I'll rerun with JSON files instead.

`drivers.asm` has the most hits. I'll read those lines and the framebuffer constants.

This is the main finding. I'll check how the sandbox's framebuffer mapping depends on the fixed 1024×768 constants.

I have what I need, so I'll record the findings in the sketch file.

I read zero's framebuffer code, and it changes the plan. My earlier hardware, PCI and paging sections were redundant, because zero already has most of that. The new section 12 of 

 supersedes sections 8 to 11 for zero. I haven't assembled or run anything.

**What zero already does**
- **Framebuffer setup:** `fb_init` in `drivers.asm` scans PCI for the Bochs VGA device, saves the framebuffer address in `g_lfb_phys` and programs the same Dispi registers I wrote about. It is hard-wired to 1024×768×32.
- **No Multiboot conflict:** the framebuffer is programmed directly rather than taken from the Multiboot info, so that worry is settled.

**What blocks a runtime mode change**
- **Fixed constants:** all the draw code uses compile-time constants for width, height and stride. About 110 framebuffer-related lines in `drivers.asm` are affected, plus fixed-size uses in `kernel.asm`.
- **Sandbox mapping:** `sandbox.asm` maps the app framebuffer as exactly 736 pages and publishes fixed size and stride to apps. A mode change would have to rebuild those page tables and update those fields.
- **Fixed scaling:** the 160×120 blit routines scale by a fixed 4× or 6× for the 1024×768 layout.

**Suggested approach**
- Turn the size constants into variables.
- Split `fb_init` so the PCI scan runs once and a separate `fb_set_mode` does the register writes.
- Start with modes smaller than 1024×768 (800×600, 640×480), since the existing mapping already covers them.
- Pause or kill the running sandbox app during the switch.

I didn't read `kernel.asm`'s fixed-size uses in detail, and I haven't tested any of this.

_Tools: Running code (Completed), Run python with write (Completed), Running code (Completed), Running code (Completed), Run python with write (Completed)_

---

## You

<decision_response>What next?: Draft the patch for zero</decision_response>

---

## Quick

I'll gather the exact lines the patch needs to touch before drafting it.

The full list is about 45 places. Many are layout details such as the HUD, console and 160×120 blits that would stay fixed. I'll write the patch as a documented diff covering the core pieces.

I drafted the patch as a document, not applied code: 

. It's untested, and I haven't touched your repo.

**What it contains**
1. **Constants:** the old size values become defaults, and runtime variables hold the current width, height and stride.
2. **`fb_set_mode(w, h)`:** the Dispi register writes split out of `fb_init`. It accepts only 640, 800 or 1024 wide and 480 to 768 tall at 32 bpp, and publishes the new geometry.
3. **Conversion list:** about 30 fixed-size sites in `drivers.asm`, plus one in `kernel.asm`, are listed by line number. Four mechanical rewrite patterns cover them.
4. **`sandbox_apply_mode`:** a skeleton that rebuilds the app's framebuffer mapping and size fields, and must run only while no app is running.
5. **Console command:** a `mode WxH` command that kills the sandbox, switches mode, clears the console and redraws.

**Recommended first step:** keep the virtual width at 1024 and the stride at 4096, and change only the visible width and height. The app's page mapping and size fields then stay valid, so you can skip the sandbox rebuild. Narrower modes with a different stride break the one-page-per-scanline mapping, and the patch flags that risk.

**Caveats**
- **Unchecked sites:** I only skimmed the 160×120 blit routines and the console layout, so some sites may need hand-tuning.
- **Ownership:** this is your repo, and the patch is a starting point for your review.

_Tools: Running code (Completed), Run python with write (Completed)_

---

## You

<decision_response>What next?: Minimal variant only</decision_response>

---

## Quick

I'll check the exact source around `fb_init` and `bga_write` so the minimal patch matches it.

Now I have the exact structure. I'll write the minimal patch as a real, self-contained diff.

I wrote the minimal patch as a document, not applied code: 

. It's untested, I haven't assembled it, and I haven't touched your repo.

**How it works**
- **One new routine:** `fb_set_res(w, h)` in `src/drivers.asm`. It accepts only 640×480, 800×600 or 1024×768 at 32 bpp and returns 0 on success or -1 otherwise.
- **Fixed pitch:** it reuses the existing `bga_write` and Dispi constants but keeps the virtual width at 1024. The stride therefore stays 4096, every row calculation in the draw code stays correct, and the sandbox mapping and size fields stay valid. No edits are needed in `sandbox.asm` or `kernel.asm`, except an optional `mode` console command.
- **What you see:** smaller modes show the top-left part of the 1024×768 buffer.

**Limits**
- **Off-screen text:** the HUD, console and mouse clamp still assume 1024×768, so some text sits off-screen at smaller modes. The fuller patch fixes that.
- **Sandbox:** don't call `fb_set_res` while a Ring-3 app is running. Kill the sandbox first, as ESC does.
- **Assembler:** `mov si, bx` may need to become `movzx esi, bx` for nasm.

**To test:** build and boot under QEMU as the README describes, add the `mode` command, run `mode 800`, then `mode 1024` to return.

This is draft code written from my read of your source, so please review it against your current main. I haven't yet confirmed that the patent's claims don't read on it, though all three family patents show as expired.

_Tools: Running code (Completed), Run python with write (Completed)_

---

## You

<decision_response>What next?: Add the console command</decision_response>

---

## Quick

I'll read zero's command loop in `kernel.asm` so the hook matches how it parses commands.

Next I'll read the shell loop, the `clear` handler and `str_startswith` to match their conventions exactly.

I drafted the console command as a patch document: 

. It's untested, and I haven't touched your repo.

**What it adds to `src/kernel.asm`**
- **Command:** `mode 640`, `mode 800` or `mode 1024`, which maps to 640×480, 800×600 and 1024×768 respectively.
- **How it matches zero's shell:** it uses the same prefix match as the `run160` commands. The new handler ends with `jmp .shell_loop`, and anything that doesn't match still falls through to the existing AI handler.
- **Behavior:** it parses the width, calls `fb_set_res` from the minimal patch, clears the console and prints "mode set". Bad input prints a usage line. It's safe to run from the prompt because no sandbox app can be running there.
- **Other edits:** an extern for `fb_set_res`, the command strings, and one new line in the help text.

**Things to check before using it**
- **Bare `mode`:** it doesn't match the command, so it falls through to the AI handler. The patch notes how to add a usage message for it.
- **Input assumptions:** I assumed `line_buf` is NUL-terminated and starts at the typed text, and that the help text is one `db` sequence ending in `db 0`.
- **Text placement:** at smaller modes some console text may sit off-screen, because the console layout still assumes 1024×768. `mode 1024` restores it.
- **Assembler:** I haven't assembled or run it.

You now have the full set of draft files:
- 


- 


- 


- 


- 





Correction: please disregard the sources block above, as it doesn't reference a stored memory.

_Tools: Running code (Completed), Running code (Completed), Run python with write (Completed)_

---

## You

<decision_response>What next?: Bundle the files</decision_response>

---

## Quick

I'll bundle the five draft files into one zip.

The bundle is ready: 

. It holds five Markdown files:

- `display_mode_SPEC_nocode.md`: the code-free spec, meant for the implementer.
- `display_mode_SKETCH_nasm.md`: the NASM sketch with notes on zero's framebuffer code.
- `zero_display_mode.patch.md`: the full patch.
- `zero_minimal_mode.patch.md`: the minimal `fb_set_res` patch.
- `zero_mode_command.patch.md`: the `mode` console command.

All of it is untested, and the patches are drafts for you to review against your repo. Nothing has been assembled or run.

**Reminders**
- The patent family shows as expired, but that is Google's assumption, and a patent attorney should confirm it before any commercial use.
- This isn't a strict clean room, since I read the patent and wrote the code in the same session. For a defensible one, have someone implement from the spec file alone.

_Tools: Run python with write (Completed)_

---

## You

Open bundle zip please

---

## Quick

A zip can't be opened in the viewer, so I'll open the spec file from the bundle instead.

I opened the spec, 

, because the viewer can't open zip files.

The other four files are in 

, and I can open any of them the same way. Which would you like?

_Tools: Opening in tab (Completed)_

---

## You

Open bundle. Zip

---

## Quick

I'll try opening the zip directly.

I sent the zip to the viewer: 

. The tab was set up as a text viewer, so it may not show the contents properly, since viewers generally can't browse inside a zip.

If it shows garbled text or nothing, you can open the five files individually. They're in the same folder, and I can open any of them for you. Your phone's file manager can also unzip it.

_Tools: Opening in tab (Completed)_

---
