.intel_syntax noprefix
.globl _start

.section .bss
.lcomm buffer, 1024
.lcomm path, 1024

.section .data
addr:
        .short 0x0002             # AF_INET
        .short 0x5000             # Port
        .long 0x00000000          # 0.0.0.0
        .fill 8,1,0               # Zero padding

response:
        .asciz "HTTP/1.0 200 OK\r\n\r\n"

.section .text
_start:
        # socket(AF_INET, SOCK_STREAM, 0)
        mov rdi, 0x02
        mov rsi, 0x01
        xor rdx, rdx
        mov rax, 0x29
        syscall
        mov r12, rax              # save server socket fd

        # bind(server_fd, &addr, 16)
        mov rdi, r12
        lea rsi, [rip + addr]
        mov rdx, 0x10
        mov rax, 0x31
        syscall

        # listen(server_fd, 1)
        mov rax, 0x32
        mov rdi, r12
        mov rsi, 0x00
        syscall

loop:
        # accept(server_fd, NULL, NULL)
        mov rax, 0x2b
        mov rdi, r12
        xor rsi, rsi
        xor rdx, rdx
        syscall
        mov r9, rax               # client fd

        # read(client_fd, buffer, 1024)
        mov rdi, r9
        lea rsi, [rip + buffer]
        mov rdx, 0x400
        mov rax, 0x00
        syscall

        # Request: "GET /path HTTP/1.0"
        # Start from index 4 until space
        lea rsi, [rip + buffer]   # rsi = buffer base
        lea rdi, [rip + path]     # rdi = path base
        mov rcx, 4                # start index = 4
parse_path:
        mov al, [rsi + rcx]       # al = buffer[rcx]
        cmp al, 0x20              # space?
        je continue
        mov [rdi + rcx - 4], al   # path[rcx-4] = buffer[rcx]
        inc rcx
        jmp parse_path

continue:
        mov byte ptr [rdi + rcx - 4], 0  # null terminate string

        # open(path, O_RDONLY, 0)
        mov rax, 0x02
        lea rdi, [rip + path]
        xor rsi, rsi
        xor rdx, rdx
        syscall
        mov r8, rax               # file fd

        # read(file_fd, buffer, 1024)
        mov rdi, r8
        lea rsi, [rip + buffer]
        mov rdx, 0x400
        mov rax, 0x00
        syscall
        mov r10, rax              # save bytes_read

        mov rax, 0x03
        syscall

        # write(client_fd, response, response_len)
        mov rax, 0x01
        mov rdi, r9
        lea rsi, [rip + response]
        mov rdx, 19               # length of response
        syscall

        # write(client_fd, buffer, bytes_read)
        mov rdi, r9
        mov rdx, r10
        mov rax, 0x01
        lea rsi, [rip + buffer]
        syscall

        # close(client_fd)
        mov rax, 0x03
        mov rdi, r9
        syscall
		jmp loop

        # exit(0)
        mov rax, 0x3c
        xor rdi, rdi
        syscall


