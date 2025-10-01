.intel_syntax noprefix
.globl _start

_start:
        mov rdi, 0x02
        mov rsi, 0x01
        mov rdx, 0x00
        mov rax, 0x29
        syscall

        xor rdi, rdi
        mov rax, 0
