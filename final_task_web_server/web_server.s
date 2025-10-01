.intel_syntax noprefix

.section .bss
.lcomm buffer, 0x400
.lcomm write_buffer, 0x400
.lcomm path, 0x400
.lcomm server_fd, 0x08
.lcomm client_fd, 0x08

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
    mov [rip + server_fd], rax

    # bind(server_fd, &addr, sizeof(addr))
    mov rdi, [rip + server_fd]
    lea rsi, [rip + addr]
    mov rdx, 16
    mov rax, 49
    syscall

    # listen(server_fd, backlog)
    mov rdi, [rip + server_fd]
    xor rsi, rsi
    mov rax, 50
    syscall

loop:

    # accept(server_fd, NULL, NULL)
    mov rdi, [rip + server_fd]
    xor rsi, rsi 
    xor rdx, rdx
    mov rax, 43
    syscall
	mov [rip + client_fd], rax

    # fork()
    mov rax, 57
    syscall

    cmp rax, 0
    je handle_client      # Child process jumps
    
    # Parent process closes its copy of the client FD and loops
    mov rdi, [rip + client_fd]
    mov rax, 3
    syscall
    jmp loop

handle_client:
    # Child: close server socket
    mov rdi, [rip + server_fd]
    mov rax, 3
    syscall

    mov rdi, [rip + client_fd] # Client FD from rbx
    lea rsi, [rip + buffer]
    mov rdx, 0x400
    mov rax, 0
    syscall
    mov r12, rax

    cmp byte ptr [rip + buffer], 'G'
    jne handle_post

handle_get:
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
    mov rdi, [rip + client_fd] # Client FD from rbx
    lea rsi, [rip + response]
    mov rdx, 19
    mov rax, 1
    syscall

    # write(client_fd, file_content, bytes_read)
    mov rdi, [rip + client_fd]         # Client FD from rbx
    lea rsi, [rip + buffer]
    mov rdx, r14          # Bytes read from r14
    mov rax, 1
    syscall

    # close(client_fd)
    mov rdi, [rip + client_fd]
    mov rax, 3
    syscall

    # exit(0)
    xor rdi, rdi
    mov rax, 60
    syscall
    jmp done
    

handle_post:
    # Determine the header size. total size - size upto : \r\n\r\n.
    lea r9, [rip + buffer]
    xor r8, r8
content_size_loop:
    mov al, [r9 + r8]
    cmp al, '\r'
    jne next_byte
    cmp byte ptr [r9 + r8 + 1], '\n'
    jne next_byte
    cmp byte ptr [r9 + r8 + 2], '\r'
    jne next_byte
    cmp byte ptr [r9 + r8 + 3], '\n'
    jne next_byte
    # Found \r\n\r\n at r8
    add r8, 4
    jmp header_found # r8 contains headers size.

next_byte:
    inc r8
    jmp content_size_loop 

header_found:
    lea r10, [rip + buffer]
    add r10, r8  # Now read r12 bytes.
    lea r11, [rip + write_buffer]
	xor rax, rax
	sub r12, r8
	inc r12

loop_read:
    cmp rax, r12
    je parse_path_begin
    mov bl, [r10 + rax]
    mov [r11 + rax], bl
    inc rax
    jmp loop_read


    # r8 contains the content size.
    # Parse file path from buffer.
parse_path_begin:
    mov rcx, 5
    lea rsi, [rip + buffer]
    lea rdi, [rip + path]

parse_path_post:
    mov al, [rsi + rcx]
    cmp al, ' '
    je continue_post
    mov [rdi + rcx - 5], al
    inc rcx
    jmp parse_path_post

continue_post:
    mov byte ptr [rdi + rcx - 4], 0 # Null terminate path

	# open
    lea rdi, [rip + path] 
    mov rsi, 0x41 # Write only
    mov rdx, 0x1ff
    mov rax, 2
    syscall
    mov r13, rax          # File FD -> r13

    # write(file_fd, buffer, sizeof(buffer))
    dec r12
    mov rdi, r13          # File FD from r13
    lea rsi, [rip + write_buffer]
    mov rdx, r12
    mov rax, 0x01
    syscall
    mov r14, rax          # Bytes read -> r14

    # close(file_fd)
    mov rdi, r13          # File FD from r13
    mov rax, 3
    syscall

    # write(client_fd, http_header, len)
    mov rdi, [rip + client_fd]          # Client FD from rbx
    lea rsi, [rip + response]
    mov rdx, 19
    mov rax, 1
    syscall

    # close(client_fd)
    mov rdi, [rip + client_fd]
    mov rax, 3
    syscall

    # exit(0)
    xor rdi, rdi
    mov rax, 60
    syscall

done:
