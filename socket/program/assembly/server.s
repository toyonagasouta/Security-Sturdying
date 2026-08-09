	.file	"c_server.c"
	.text
	.section	.rodata
.LC0:
	.string	"socket failed"
.LC1:
	.string	"bind failed"
.LC2:
	.string	"listen failed"
.LC3:
	.string	"listening on port %d\n"
.LC4:
	.string	"accept faild"
.LC5:
	.string	"Connected by %s:%d\n"
.LC6:
	.string	"recv failed"
.LC7:
	.string	"Received: %s\n"
	.text
	.globl	main
	.type	main, @function
main:
.LFB6:
	.cfi_startproc
	endbr64
	pushq	%rbp
	.cfi_def_cfa_offset 16
	.cfi_offset 6, -16
	movq	%rsp, %rbp
	.cfi_def_cfa_register 6
	pushq	%rbx
	subq	$1112, %rsp
	.cfi_offset 3, -24
	movq	%fs:40, %rax
	movq	%rax, -24(%rbp)
	xorl	%eax, %eax
	movl	$16, -1108(%rbp)
	movl	$0, %edx
	movl	$1, %esi
	movl	$2, %edi
	call	socket@PLT
	movl	%eax, -1104(%rbp)
	cmpl	$0, -1104(%rbp)
	jns	.L2
	leaq	.LC0(%rip), %rax
	movq	%rax, %rdi
	call	perror@PLT
	movl	$1, %edi
	call	exit@PLT
.L2:
	leaq	-1088(%rbp), %rax
	movl	$16, %edx
	movl	$0, %esi
	movq	%rax, %rdi
	call	memset@PLT
	movw	$2, -1088(%rbp)
	movl	$0, -1084(%rbp)
	movl	$5000, %edi
	call	htons@PLT
	movw	%ax, -1086(%rbp)
	leaq	-1088(%rbp), %rcx
	movl	-1104(%rbp), %eax
	movl	$16, %edx
	movq	%rcx, %rsi
	movl	%eax, %edi
	call	bind@PLT
	testl	%eax, %eax
	jns	.L3
	leaq	.LC1(%rip), %rax
	movq	%rax, %rdi
	call	perror@PLT
	movl	-1104(%rbp), %eax
	movl	%eax, %edi
	call	close@PLT
	movl	$1, %edi
	call	exit@PLT
.L3:
	movl	-1104(%rbp), %eax
	movl	$1, %esi
	movl	%eax, %edi
	call	listen@PLT
	testl	%eax, %eax
	jns	.L4
	leaq	.LC2(%rip), %rax
	movq	%rax, %rdi
	call	perror@PLT
	movl	-1104(%rbp), %eax
	movl	%eax, %edi
	call	close@PLT
	movl	$1, %edi
	call	exit@PLT
.L4:
	movl	$5000, %esi
	leaq	.LC3(%rip), %rax
	movq	%rax, %rdi
	movl	$0, %eax
	call	printf@PLT
	leaq	-1108(%rbp), %rdx
	leaq	-1072(%rbp), %rcx
	movl	-1104(%rbp), %eax
	movq	%rcx, %rsi
	movl	%eax, %edi
	call	accept@PLT
	movl	%eax, -1100(%rbp)
	cmpl	$0, -1100(%rbp)
	jns	.L5
	leaq	.LC4(%rip), %rax
	movq	%rax, %rdi
	call	perror@PLT
	movl	-1104(%rbp), %eax
	movl	%eax, %edi
	call	close@PLT
	movl	$1, %edi
	call	exit@PLT
.L5:
	movzwl	-1070(%rbp), %eax
	movzwl	%ax, %eax
	movl	%eax, %edi
	call	ntohs@PLT
	movzwl	%ax, %ebx
	movl	-1068(%rbp), %eax
	movl	%eax, %edi
	call	inet_ntoa@PLT
	movl	%ebx, %edx
	movq	%rax, %rsi
	leaq	.LC5(%rip), %rax
	movq	%rax, %rdi
	movl	$0, %eax
	call	printf@PLT
	leaq	-1056(%rbp), %rsi
	movl	-1100(%rbp), %eax
	movl	$0, %ecx
	movl	$1024, %edx
	movl	%eax, %edi
	call	recv@PLT
	movq	%rax, -1096(%rbp)
	cmpq	$0, -1096(%rbp)
	jns	.L6
	leaq	.LC6(%rip), %rax
	movq	%rax, %rdi
	call	perror@PLT
	jmp	.L7
.L6:
	leaq	-1056(%rbp), %rdx
	movq	-1096(%rbp), %rax
	addq	%rdx, %rax
	movb	$0, (%rax)
	leaq	-1056(%rbp), %rax
	movq	%rax, %rsi
	leaq	.LC7(%rip), %rax
	movq	%rax, %rdi
	movl	$0, %eax
	call	printf@PLT
	movq	-1096(%rbp), %rdx
	leaq	-1056(%rbp), %rsi
	movl	-1100(%rbp), %eax
	movl	$0, %ecx
	movl	%eax, %edi
	call	send@PLT
.L7:
	movl	-1100(%rbp), %eax
	movl	%eax, %edi
	call	close@PLT
	movl	-1104(%rbp), %eax
	movl	%eax, %edi
	call	close@PLT
	movl	$0, %eax
	movq	-24(%rbp), %rdx
	subq	%fs:40, %rdx
	je	.L9
	call	__stack_chk_fail@PLT
.L9:
	movq	-8(%rbp), %rbx
	leave
	.cfi_def_cfa 7, 8
	ret
	.cfi_endproc
.LFE6:
	.size	main, .-main
	.ident	"GCC: (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0"
	.section	.note.GNU-stack,"",@progbits
	.section	.note.gnu.property,"a"
	.align 8
	.long	1f - 0f
	.long	4f - 1f
	.long	5
0:
	.string	"GNU"
1:
	.align 8
	.long	0xc0000002
	.long	3f - 2f
2:
	.long	0x3
3:
	.align 8
4:
