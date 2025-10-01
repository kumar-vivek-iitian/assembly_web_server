.intel_syntax noprefix
.globl _start

_start:
        xor rdi, rdi
        mov rax, 60
        syscall

