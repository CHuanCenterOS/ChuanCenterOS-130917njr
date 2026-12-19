[org 0x7C00]
[bits 16]

start:
	mov si, msg_disk_reading
	call println

	;读磁盘，后面直接跳转
	mov ah, 0x02
	mov al, 16
	mov ch, 0
	mov cl, 2
	mov dh, 0
	mov bx, 0x0000
	mov es, bx
	mov bx, 0x0600
	int 0x13
	jc fail

	mov si, msg_disk_success
	call println
	jmp 0x0000:0x0600

;打印
print:
	lodsb
	test al, al
	jz .done
	mov ah, 0x0E
	int 0x10
	jmp print
.done:
	ret

;打印并换行
println:
	call print

	;开始换行
	mov ah, 0x0E
	mov al, 0x0A
	int 0x10
	mov al, 0x0D
	int 0x10

	;返回
	ret

; 如果读取失败就尝试再次读取
fail:
	mov si, msg_disk_failed
	call print
	jmp $

msg_disk_reading db "[BOOT] Reading kernel from disk...", 0

msg_disk_failed db "[FAIL] Disk read error!", 0

msg_disk_success db "[BOOT] Kernel loaded successfully. Jumping...", 0

ones db 0
tens db 0
hundreds db 0

times 510-($-$$) db 0
dw 0xAA55