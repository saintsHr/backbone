ARCH_CC := gcc
ARCH_CXX := g++
ARCH_AS := nasm
ARCH_LD := ld

ARCH_FLAGS_C := \
    -m64 -mcmodel=kernel -mno-red-zone

ARCH_FLAGS_AS := \
    -f elf64

ARCH_FLAGS_LD := \
    -m elf_x86_64

ARCH_SCRIPT_LD := linker/x86_64.ld

ARCH_LIBS :=

QEMU := qemu-system-x86_64

QEMU_FLAGS := \
    -machine q35 -m 256M -cdrom
