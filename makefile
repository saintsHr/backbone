NAME := backbone

ARCHS := $(patsubst config/arch/%.mk,%,$(wildcard config/arch/*.mk))

ifndef ARCH
$(error ARCH not specified. Usage: make ARCH=<arch>. Available: $(ARCHS))
endif

ifeq ($(filter $(ARCH),$(ARCHS)),)
$(error Invalid ARCH '$(ARCH)'. Available: $(ARCHS))
endif

ifeq ($(filter $(MODE),debug release),)
$(error Invalid MODE '$(MODE)'. Available: debug release)
endif

ROOT := $(abspath .)

ARCH_SCRIPT_LD := $(ROOT)/$(ARCH_SCRIPT_LD)

BUILD := build/$(ARCH)/$(MODE)

OBJDIR := $(BUILD)/obj
DEPDIR := $(BUILD)/dep
BINDIR := $(BUILD)/bin
ISODIR := $(BUILD)/iso

ISO_ROOT := $(ISODIR)

KERNEL_ELF := $(BINDIR)/$(NAME).elf
KERNEL_ISO := $(BINDIR)/$(NAME).iso

include config/arch/$(ARCH).mk

CC := $(ARCH_CC)
CXX := $(ARCH_CXX)
AS := $(ARCH_AS)
LD := $(ARCH_LD)
LIMINE := limine
XORRISO := xorriso

INCLUDE := \
    -Iinclude -Iinclude/arch/$(ARCH)

COMMON_FLAGS := \
    -ffreestanding -fno-pie -fno-pic -fno-stack-protector \
    -fno-builtin -Wall -Wextra -Werror -ffile-prefix-map=$(ROOT)=.

ifeq ($(MODE),debug)
MODE_FLAGS := \
	-O0 -g3
else
MODE_FLAGS := \
	-O3 -DNDEBUG
endif

FLAGS_C := \
    $(ARCH_FLAGS_C) $(COMMON_FLAGS) $(MODE_FLAGS) \
    -MMD -MP -std=gnu17 $(INCLUDE)

FLAGS_CXX := \
    $(ARCH_FLAGS_C) $(COMMON_FLAGS) $(MODE_FLAGS) \
    -fno-exceptions -fno-rtti -fno-threadsafe-statics \
    -fno-use-cxa-atexit -MMD -MP -std=gnu++17 $(INCLUDE)

FLAGS_ASM := \
	$(ARCH_FLAGS_AS)

FLAGS_LD := \
	$(ARCH_FLAGS_LD) -T $(ARCH_SCRIPT_LD) -nostdlib

SRC_C := $(shell find src -type f -name '*.c')
SRC_CXX := $(shell find src -type f -name '*.cpp')
SRC_ASM := $(shell find src -type f -name '*.asm')

OBJ_C := $(patsubst src/%.c,$(OBJDIR)/%.c.o,$(SRC_C))
OBJ_CXX := $(patsubst src/%.cpp,$(OBJDIR)/%.cpp.o,$(SRC_CXX))
OBJ_ASM := $(patsubst src/%.asm,$(OBJDIR)/%.asm.o,$(SRC_ASM))

OBJ := $(OBJ_C) $(OBJ_CXX) $(OBJ_ASM)

DEP := $(patsubst $(OBJDIR)/%.o,$(DEPDIR)/%.d,$(OBJ))

ifeq ($(wildcard $(ARCH_SCRIPT_LD)),)
$(error No linker script found)
endif

ifeq ($(strip $(SRC_ASM)$(SRC_C)$(SRC_CXX)),)
$(error No source files found)
endif

.PHONY: all iso run clean

all: $(KERNEL_ELF)

$(OBJDIR)/%.c.o: src/%.c
	@mkdir -p $(dir $@)
	@mkdir -p $(dir $(DEPDIR)/$*.d)
	@echo "[C] $<"
	@$(CC) $(FLAGS_C) -MF $(DEPDIR)/$*.d -c $< -o $@

$(OBJDIR)/%.cpp.o: src/%.cpp
	@mkdir -p $(dir $@)
	@mkdir -p $(dir $(DEPDIR)/$*.d)
	@echo "[CPP] $<"
	@$(CXX) $(FLAGS_CXX) -MF $(DEPDIR)/$*.d -c $< -o $@

$(OBJDIR)/%.asm.o: src/%.asm
	@mkdir -p $(dir $@)
	@echo "[AS] $<"
	@$(AS) $(FLAGS_ASM) $< -o $@

$(KERNEL_ELF): $(OBJ) $(ARCH_SCRIPT_LD)
	@mkdir -p $(dir $@)
	@echo "[LD] $@"
	@$(LD) $(FLAGS_LD) -o $@ $(OBJ) $(ARCH_LIBS)

iso: $(KERNEL_ISO)

$(KERNEL_ISO): $(KERNEL_ELF) boot/limine.conf
	@echo "[ISO] $@"

	@rm -rf $(ISO_ROOT)
	@mkdir -p $(ISO_ROOT)/boot
	@mkdir -p $(ISO_ROOT)/EFI/BOOT

	@cp $(KERNEL_ELF) $(ISO_ROOT)/boot/$(NAME).elf
	@cp boot/limine.conf $(ISO_ROOT)/boot/limine.conf

	@cp /usr/share/limine/limine-bios.sys $(ISO_ROOT)/boot/
	@cp /usr/share/limine/limine-bios-cd.bin $(ISO_ROOT)/boot/
	@cp /usr/share/limine/limine-uefi-cd.bin $(ISO_ROOT)/boot/

	@cp /usr/share/limine/BOOTX64.EFI $(ISO_ROOT)/EFI/BOOT/

	@$(XORRISO) -as mkisofs \
		-R -r -J \
		-b boot/limine-bios-cd.bin \
		-no-emul-boot \
		-boot-load-size 4 \
		-boot-info-table \
		-hfsplus \
		-apm-block-size 2048 \
		--efi-boot boot/limine-uefi-cd.bin \
		--protective-msdos-label \
		$(ISO_ROOT) \
		-o $@ > /dev/null 2>&1

	@$(LIMINE) bios-install $@ > /dev/null 2>&1

run: $(KERNEL_ISO)
	@echo "[RUN] $(KERNEL_ISO)"
	@$(QEMU) $(QEMU_FLAGS) $(KERNEL_ISO) > /dev/null 2>&1

clean:
	@echo "[RM] $(BUILD)"
	@rm -rf $(BUILD)

-include $(DEP)
