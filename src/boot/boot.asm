bits 64

global _start
extern kmain

section .text.entry

_start:
    sub rsp, 8
    call kmain
    add rsp, 8
.halt:
    cli
    hlt
    jmp .halt
