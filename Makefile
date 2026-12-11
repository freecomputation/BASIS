GFORTRAN ?= gfortran
NASM     ?= nasm
LD       ?= ld
XORRISO  ?= xorriso
QEMU     ?= qemu-system-x86_64
OVMF     ?= /usr/share/OVMF/OVMF_CODE.fd

LIMINE_DIR := third_party/limine
BUILD      := build
ISO_ROOT   := $(BUILD)/iso_root
KERNEL     := $(BUILD)/b27-core.elf
ISO        := $(BUILD)/b27.iso

.PHONY: all clean run-bios run-uefi

all: $(ISO)

$(LIMINE_DIR)/limine:
	mkdir -p third_party
	git clone https://github.com/limine-bootloader/limine.git --branch=v10.x-binary --depth=1 $(LIMINE_DIR)
	$(MAKE) -C $(LIMINE_DIR)

$(BUILD)/b27c0: seed/b27c0.f90
	mkdir -p $(BUILD)
	$(GFORTRAN) -std=f2018 -O2 -Wall -Wextra seed/b27c0.f90 -o $@

$(BUILD)/boot.asm: core/boot.b27 $(BUILD)/b27c0
	./$(BUILD)/b27c0 core/boot.b27 $@

$(BUILD)/boot.o: $(BUILD)/boot.asm
	$(NASM) -f elf64 $< -o $@

$(BUILD)/x64_trampoline.o: core/x64_trampoline.asm
	mkdir -p $(BUILD)
	$(NASM) -f elf64 $< -o $@

$(KERNEL): $(BUILD)/x64_trampoline.o $(BUILD)/boot.o core/linker.ld
	$(LD) -m elf_x86_64 -nostdlib -static -z max-page-size=0x1000 -T core/linker.ld \
		$(BUILD)/x64_trampoline.o $(BUILD)/boot.o -o $@

$(ISO): $(KERNEL) boot/limine.conf $(LIMINE_DIR)/limine
	rm -rf $(ISO_ROOT)
	mkdir -p $(ISO_ROOT)/boot/limine $(ISO_ROOT)/EFI/BOOT
	cp $(KERNEL) $(ISO_ROOT)/boot/b27-core.elf
	cp boot/limine.conf $(ISO_ROOT)/boot/limine/
	cp $(LIMINE_DIR)/limine-bios.sys $(LIMINE_DIR)/limine-bios-cd.bin \
		$(LIMINE_DIR)/limine-uefi-cd.bin $(ISO_ROOT)/boot/limine/
	cp $(LIMINE_DIR)/BOOTX64.EFI $(ISO_ROOT)/EFI/BOOT/
	$(XORRISO) -as mkisofs -R -r -J -b boot/limine/limine-bios-cd.bin \
		-no-emul-boot -boot-load-size 4 -boot-info-table -hfsplus \
		-apm-block-size 2048 --efi-boot boot/limine/limine-uefi-cd.bin \
		-efi-boot-part --efi-boot-image --protective-msdos-label \
		$(ISO_ROOT) -o $(ISO)
	./$(LIMINE_DIR)/limine bios-install $(ISO)

run-bios: $(ISO)
	$(QEMU) -M q35 -m 512M -cdrom $(ISO) -serial stdio

run-uefi: $(ISO)
	$(QEMU) -M q35 -m 512M -bios $(OVMF) -cdrom $(ISO) -serial stdio

clean:
	rm -rf $(BUILD)
