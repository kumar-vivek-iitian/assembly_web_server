.intel_syntax noprefix

.section .bss
.lcomm buffer, 0x400
.lcomm path, 0x400

.section .data
addr:
    .short 0x02       
    .short 0x5000    
    .long 0x00000000
    .fill 8,1,0

response:
    .asciz "HTTP/1.0 200 OK\r\n\r\n"

.section .text
.globl _start
_start:
    # socket(AF_INET, SOCK_STREAM, 0)
    mov rdi, 2
    mov rsi, 1
    xor rdx, rdx
    mov rax, 41
    syscall
    mov r12, rax          # Server FD -> r12

    # bind(server_fd, &addr, sizeof(addr))
    mov rdi, r12
    lea rsi, [rip + addr]
    mov rdx, 16
    mov rax, 49
    syscall

    # listen(server_fd, backlog)
    mov rdi, r12
    xor rsi, rsi
    mov rax, 50
    syscall

loop:

    # accept(server_fd, NULL, NULL)
    mov rdi, r12
    xor rsi, rsi
    xor rdx, rdx
    mov rax, 43
    syscall
    mov rbx, rax          # Client FD -> rbx

    # fork()
    mov rax, 57
    syscall

    cmp rax, 0
    je handle_client      # Child process jumps
    
    # Parent process closes its copy of the client FD and loops
    mov rdi, rbx
    mov rax, 3
    syscall
    jmp loop

handle_client:
    # Child: close server socket
    mov rdi, r12
    mov rax, 3
    syscall

    # read(client_fd, buffer, sizeof(buffer))
    mov rdi, rbx          # Client FD from rbx
    lea rsi, [rip + buffer]
    mov rdx, 0x400
    mov rax, 0
    syscall

    # Parse file path from buffer.
    mov rcx, 4
    lea rsi, [rip + buffer]
    lea rdi, [rip + path]
parse_path:
    mov al, [rsi + rcx]
    cmp al, 0x20
    je continue
    mov [rdi + rcx - 4], al
    inc rcx
    jmp parse_path

continue:
    mov byte ptr [rdi + rcx - 4], 0 # Null terminate path

	# open
    lea rdi, [rip + path] 
    xor rsi, rsi
    xor rdx, rdx
    mov rax, 2
    syscall
    mov r13, rax          # File FD -> r13

    # read(file_fd, buffer, sizeof(buffer))
    mov rdi, r13          # File FD from r13
    lea rsi, [rip + buffer]
    mov rdx, 0x400
    mov rax, 0
    syscall
    mov r14, rax          # Bytes read -> r14

    # close(file_fd)
    mov rdi, r13          # File FD from r13
    mov rax, 3
    syscall

    # write(client_fd, http_header, len)
    mov rdi, rbx          # Client FD from rbx
    lea rsi, [rip + response]
    mov rdx, 19
    mov rax, 1
    syscall

    # write(client_fd, file_content, bytes_read)
    mov rdi, rbx          # Client FD from rbx
    lea rsi, [rip + buffer]
    mov rdx, r14          # Bytes read from r14
    mov rax, 1
    syscall

    # close(client_fd)
    mov rdi, rbx
    mov rax, 3
    syscall

    # exit(0)
    xor rdi, rdi
    mov rax, 60
    syscall
