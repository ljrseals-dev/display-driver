NASM    := nasm
LD      := ld
OBJCOPY := objcopy
AFLAGS  := -f elf64 -Isrc/
LDFLAGS := -m elf_x86_64 -T linker.ld -nostdlib -z max-page-size=0x1000

BUILD   := build
OBJS    := $(BUILD)/boot.o $(BUILD)/long.o $(BUILD)/pci.o $(BUILD)/dispi.o \
           $(BUILD)/fb.o $(BUILD)/font.o $(BUILD)/util.o $(BUILD)/kmain.o

.PHONY: all clean run

all: $(BUILD)/kernel.elf

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/%.o: src/%.asm src/defs.inc | $(BUILD)
	$(NASM) $(AFLAGS) $< -o $@

$(BUILD)/kernel.elf64: $(OBJS) linker.ld
	$(LD) $(LDFLAGS) $(OBJS) -o $@

$(BUILD)/kernel.elf: $(BUILD)/kernel.elf64
	$(OBJCOPY) -O elf32-i386 $< $@
	@ls -lh $@

run: all
	qemu-system-x86_64 -cpu qemu64 -m 128M -vga std \
		-display none -serial stdio -kernel $(BUILD)/kernel.elf

clean:
	rm -rf $(BUILD)
