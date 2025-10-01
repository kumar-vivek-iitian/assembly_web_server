.intel_syntax noprefix
.globl _start

.section .data
addr:
        .short 0x0002
        .short 0x5000
        .long 0x00000000
        .fill 8,1,0

.section .text
_start:
        mov rdi, 0x02
        mov rsi, 0x01
        xor rdx, rdx
        mov rax, 0x29
        syscall
        mov r12, rax

        # SOCKET CREATED. NOW BIND.

        mov rdi, r12
        lea rsi, [rip + addr]
        mov rdx, 0x10
        mov rax, 0x31
        syscall

        # SOCKET BINDED. NOW LISTEN.

        mov rax, 0x32
        mov rdi, r12
        mov rsi, 0x00
        syscall

        # LISTENING. NOW ACCEPT.

        mov rax, 0x2b
        mov rdi, r12
        mov rsi, 0x00
        mov rdx, 0x00
        syscall

        # ACCEPTING... NOW EXIT.

        mov rax, 0x3c
        xor rdi, rdi
        syscall

