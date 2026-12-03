# zero: `mode` console command for fb_set_res (DRAFT, UNTESTED)
# Companion to zero_minimal_mode.patch.md. Written against src/kernel.asm as read from main.
# Syntax:  mode 640 | mode 800 | mode 1024      (maps to 640x480, 800x600, 1024x768, 32bpp)
# Shell conventions used (verified in kernel.asm): commands are tested with str_eq / str_startswith
# against line_buf, handlers end with "jmp .shell_loop", and unknown input falls through to
# zapp_ai_handle_line. No sandbox app can be running at the prompt, so fb_set_res is safe here.

--- a/src/kernel.asm
+++ b/src/kernel.asm
@@ externs (near line 92)
 extern run160_program
+extern fb_set_res

@@ dispatch chain: insert BEFORE the "call zapp_ai_handle_line" fallthrough (around line 369)
     lea     rdi, [rel line_buf]
     lea     rsi, [rel cmd_str_r160_mand]
     call    str_startswith
     test    eax, eax
     jnz     .do_r160_mand
+
+    lea     rdi, [rel line_buf]
+    lea     rsi, [rel cmd_str_mode]
+    call    str_startswith
+    test    eax, eax
+    jnz     .do_mode

     lea     rdi, [rel line_buf]
     call    zapp_ai_handle_line

@@ handlers: add after .do_clear (around line 385)
 .do_clear:
     call    fb_console_clear
     jmp     .shell_loop
+
+; "mode <w>"  -- rdi walks the argument after "mode "
+.do_mode:
+    lea     rsi, [rel line_buf + 5]     ; skip "mode "
+    xor     eax, eax                    ; parsed width
+.mode_digit:
+    movzx   ecx, byte [rsi]
+    sub     ecx, '0'
+    cmp     ecx, 9
+    ja      .mode_parsed                ; non-digit (or NUL) ends the number
+    imul    eax, eax, 10
+    add     eax, ecx
+    inc     rsi
+    jmp     .mode_digit
+.mode_parsed:
+    cmp     eax, 640
+    je      .mode_640
+    cmp     eax, 800
+    je      .mode_800
+    cmp     eax, 1024
+    je      .mode_1024
+    lea     rdi, [rel msg_mode_usage]
+    call    console_write_cstr
+    jmp     .shell_loop
+.mode_640:
+    mov     edi, 640
+    mov     esi, 480
+    jmp     .mode_apply
+.mode_800:
+    mov     edi, 800
+    mov     esi, 600
+    jmp     .mode_apply
+.mode_1024:
+    mov     edi, 1024
+    mov     esi, 768
+.mode_apply:
+    call    fb_set_res
+    test    eax, eax
+    jnz     .mode_bad
+    call    fb_console_clear
+    lea     rdi, [rel msg_mode_ok]
+    call    console_write_cstr
+    jmp     .shell_loop
+.mode_bad:
+    lea     rdi, [rel msg_mode_usage]
+    call    console_write_cstr
+    jmp     .shell_loop

@@ read-only data, next to the other cmd_str_* strings (around line 1384)
 cmd_str_help:       db "help", 0
+cmd_str_mode:       db "mode ", 0
+msg_mode_ok:        db "mode set", 10, 0
+msg_mode_usage:     db "usage: mode 640 | mode 800 | mode 1024", 10, 0

@@ msg_help text (around line 1336): add one line, keeping the existing style
+    db "  mode 640|800|1024 - set resolution (640x480, 800x600, 1024x768)", 10

# --- Notes / things to verify ---
# 1. "lea rsi, [rel line_buf + 5]" assumes line_buf is a plain buffer label (it is used that way with
#    "lea rdi, [rel line_buf]"). Confirm console_readline NUL-terminates and does not store the prompt.
# 2. str_startswith matches the prefix "mode " (with the space), so a bare "mode" prints nothing special:
#    it falls to zapp_ai_handle_line. Add a cmd_str_mode_bare + str_eq check if you want bare "mode" to print usage.
# 3. msg_help may be a single db sequence ending in 0; insert the new db line BEFORE the terminating "db 0".
# 4. Registers: the shell loop reloads everything each iteration, so clobbering rax/rcx/rsi/rdi here is fine.
#    fb_set_res preserves rbx/r12 and clobbers only caller-saved registers.
# 5. After a smaller mode, fb_console_clear redraws within the 1024x768 layout, so the console text may start
#    partly off-screen (known limit from the minimal patch). Run "mode 1024" to restore.
# 6. Not assembled or run. If nasm rejects "[rel line_buf + 5]", use: lea rsi,[rel line_buf] / add rsi,5.
