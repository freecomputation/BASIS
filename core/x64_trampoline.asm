bits 64
default rel

section .limine_requests alloc write align=8

; LIMINE_REQUESTS_START_MARKER
limine_req_start:
    dq 0xf6b8f4b39de7d1ae
    dq 0xfab91a6940fcb9cf
    dq 0x785c6ed015d3e316
    dq 0x181e920a7852b9d9

; LIMINE_BASE_REVISION(3)
limine_base_rev:
    dq 0xf9562b2d5c95a6c8
    dq 0x6a7b384944536bdc
    dq 3

; LIMINE_FRAMEBUFFER_REQUEST
limine_fb_req:
    dq 0xc7b1dd30df4c8b88
    dq 0x0a82e883a194f07b
    dq 0x9d5827dcd881dd75
    dq 0xa3148604f6fab11b
    dq 0                        ; revision
    dq 0                        ; response pointer (filled by Limine)

; LIMINE_REQUESTS_END_MARKER
limine_req_end:
    dq 0xadc0e0531bb10d03
    dq 0x9572709f31764c62

section .bss
align 16
global b27_fb_addr
global b27_fb_width
global b27_fb_height
global b27_fb_pitch

b27_fb_addr:   resq 1
b27_fb_width:  resq 1
b27_fb_height: resq 1
b27_fb_pitch:  resq 1

align 16
b27_boot_stack:
    resb 16384
b27_boot_stack_top:

section .text
global _start
extern B27_MAIN

_start:
    cli
    lea rsp, [rel b27_boot_stack_top]
    and rsp, -16

    ; Hardware-lock Sacred Core read-only pages (CR0.WP = 1)
    mov rax, cr0
    or  rax, 0x10000
    mov cr0, rax

    ; Unpack Limine framebuffer response if present
    mov rax, [rel limine_fb_req + 40]
    test rax, rax
    jz .enter_basic

    mov rcx, [rax + 8]          ; framebuffer_count
    test rcx, rcx
    jz .enter_basic

    mov rbx, [rax + 16]         ; struct limine_framebuffer **framebuffers
    mov rbx, [rbx]              ; framebuffers[0]

    mov rdx, [rbx + 0]          ; address
    mov [rel b27_fb_addr], rdx
    mov rdx, [rbx + 8]          ; width
    mov [rel b27_fb_width], rdx
    mov rdx, [rbx + 16]         ; height
    mov [rel b27_fb_height], rdx
    mov rdx, [rbx + 24]         ; pitch (bytes)
    mov [rel b27_fb_pitch], rdx

.enter_basic:
    call B27_MAIN

.halt:
    cli
    hlt
    jmp .halt
