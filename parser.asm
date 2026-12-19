; 契约：本程序必须加载到 0x0600，org 与此一致
; 因此 gdt_start 的偏移值 == 物理地址

[org 0x0600]
[bits 16]

;初始化
init:
	xor ax, ax
	mov ds, ax
	mov si, msg_boot_pe
	call print16
	jmp real_start

real_start:
	cli ;关中断

	;告诉CPU，GDP的位置
	lgdt [gdt_index]
	
	; 开A20
	in al, 0x92
	or al, 0x02
	and al, 0xFE
	out 0x92, al

	;开PE
	mov eax, cr0
	or eax, 1
	mov cr0, eax

	;远跳
	jmp 0x08:pm_entry

;打印，用来提示跳转成功
print16:
	lodsb
	test al, al
	jz .done2
	mov ah, 0x0E
	int 0x10
	jmp print16
.done2:
	ret

[bits 32]
pm_entry:
	mov ax, 0x10
	mov es, ax
	mov ds, ax
	mov ss, ax
	mov gs, ax
	mov fs, ax
	mov esp, 0x90000

	;进入主程序
	jmp thread

;打印
print:

	;获取字符
	lodsb

	;看看字符是不是空的，空的就直接退出
 	test al, al
	jz .done

	;设置颜色为黑底黄字
	mov ah, 0x0E

	;开始获取段地址
	mov edi, VGA_BASE

	;计算一下edi的地址
	add edi, [vga_offset]

	;打印出字
	mov [edi], ax

	;修改vga_offset
	push ax		;保存一下ax
	mov ax, [vga_offset]
	add ax, 2
	mov [vga_offset], ax

	;还原ax
	pop ax

	jmp print
.done:
	;设置光标位置
	jmp update_cursor


;打印并换行
println:
	;保存cx的值
	push cx

	;初始化cx
	mov cx, 80

	;进入打印循环
	jmp .print

.print:
	;获取字符
	lodsb

	;看看字符是不是空的，空的就直接退出
 	test al, al
	jz .new_line

	;计算出打印了多少个字符
	dec cx

	;设置颜色为黑底黄字
	mov ah, 0x0E

	;开始获取段地址
	mov edi, VGA_BASE

	;计算一下edi的地址
	add edi, [vga_offset]

	;打印出字
	mov [edi], ax

	;修改vga_offset
	push ax		;保存一下ax
	mov ax, [vga_offset]
	add ax, 2
	mov [vga_offset], ax

	;还原ax
	pop ax

	jmp .print

.new_line:
	;修改一下vga_offset的值
	add [vga_offset], cx
	add [vga_offset], cx

	;还原cx
	pop cx

	;设置光标位置
	jmp update_cursor

;清屏
clear_screen:
	;将通用寄存器全部压入栈
	pusha

	;设置各个通用寄存器
	mov edi, VGA_BASE
	mov eax, 0x07200720
	mov ecx, 1000

	;循环打印
	rep stosd

	;将一些值初始化
	mov [vga_offset], 0

	;还原所有通用寄存器
	popa

	;设置光标位置
	jmp update_cursor

;用来控制光标位置
update_cursor:
	;保存寄存器
	pusha

	;计算位置
	mov ax, [vga_offset]
	shr ax, 1
	
	;把商保存到ah中
	mov ah, al

	;选择寄存器
	mov dx, 0x3D4
	mov al, 0x0F
	out dx, al

	;将al的数值还原
	mov al, ah

	;写入数据
	mov dx, 0x3D5
	out dx, al

	;选择寄存器
	mov dx, 0x3D4
	mov al, 0x0E
	out dx, al

	;写入数据
	mov dx, 0x3D5
	xor al, al
	out dx, al

	;还原数据
	popa

	;返回
	ret

read_0:
	
	;pusha		;保存寄存器
	
	mov dx, 0x1F2	;每次读一个
	mov al, 0x01
	out dx, al
	
	mov dx, 0x1F3	;写入低八位
	mov al, [lba_low]
	out dx, al
	
	mov dx, 0x1F4	;写入中八位
	mov al, [lba_mid]	
	out dx, al
	
	mov dx, 0x1F5	;写入高八位
	mov al, [lba_high]
	out dx, al
	
	mov dx, 0x1F6	;写入高四位以及写入数据
	mov al, 0xE0
	or al, [lba_best_high]
	out dx, al
	
	mov dx, 0x1F7	;发送读取指令
	mov al, 0x20
	out dx, al
	
	mov dx, 0x1F7

.waits:

	in al, dx		;读取状态

	and al, 0x88	;处理数据

	cmp al, 0x08

	jnz .waits

	mov dx, 0x1F0
	mov ecx, 256
	mov edi, [index]

.read:
	in ax, dx		;读取数据

	mov [edi], ax	;将数据加载到内存

	add edi, 2

	loop .read

	;popa

	ret		;返回 

;获得gdt大小
gdt_index:
	dw gdt_end - gdt_start - 1
	dd gdt_start

;gdt起始位置
gdt_start:
	dq 0

;代码段
gdt_code:
	dw 0xFFFF
	dw 0x0000
	db 0x00
	db 1001_1010b
	db 1100_1111b
	db 0x00

;数据段
gdt_data:
	dw 0xFFFF
	dw 0x0000
	db 0x00
	db 1001_0010b
	db 1100_1111b
	db 0x00

gdt_end:

thread:
	call clear_screen
	mov esi, msg_boot_pe
	call println
	mov esi, msg_boot_core
	call println
	mov esi, msg0
	call println
	mov byte [lba_low], 0x02
	mov byte [lba_mid], 0x00
	mov byte [lba_high], 0x00
	mov byte [lba_best_high], 0x00
	mov dword [index], 0x10000
	call read_0
	mov esi, msg_boot_done
	call println
	jmp $

;start开始到end结尾的都为测试变量
;start

msg0 db "reading...", 0

;end

msg_boot_pe db "PE (Protected Mode) enabled...", 0

msg_boot_core db "ChuanCenter Kernel online...", 0

msg_boot_done db "All modules initialized.", 0

VGA_BASE equ 0xB8000
vga_offset dd 0x0000

lba_low db 0
lba_mid db 0
lba_high db 0
lba_best_high db 0

index dd 0