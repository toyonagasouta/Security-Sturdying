## アセンブリ読解の為の解説
アセンブリファイルの表記ルールには主にIntel記法とAT&T記法の二つがある。ここでは、AT&T記法に合わせて解説を記述する。

# 以下は、c_server.cのアセンブルファイルserver.sの内容。
```asm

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

```

## 最低限の知識

最低限の語彙を先に整えてから仕組みの解説に入ります。

## AT&T記法の3つの基本ルール

**1. オペランドの順序が「ソース → デスティネーション」**

```asm
mov %eax, %ebx    # ebxにeaxの値をコピーする(eax → ebx)
```

「右側が書き込み先」です。数学の`=`とは逆向きなので最初は混乱しやすいですが、慣れの問題です。

**2. レジスタ名には`%`、即値(定数)には`$`**

```asm
movl $16, -1108(%rbp)   # 16という数値そのものを、rbp-1108番地に書き込む
```

`$16`は「16という値そのもの」、`%rbp`は「レジスタrbpの中身」を意味します。

**3. 命令末尾のサイズ接尾辞**

```asm
movl   # l = long(32ビット)
movq   # q = quad(64ビット)
movw   # w = word(16ビット)
movb   # b = byte(8ビット)
```

「どのサイズのデータを動かすか」を、命令名の末尾に付けて明示します。

## レジスタについて

あなたが知っている「命令レジスタ(instruction register, プログラムカウンタに近い概念)」とは別に、アセンブリを読む上でまず押さえるべきは**汎用レジスタ**です。x86-64には主要なものが以下のようにあります。

| レジスタ | 慣習的な役割(絶対ではないが、よく使われる用途) |
|---|---|
| `rax` | 計算結果、**関数の戻り値**を格納するのに使われることが多い |
| `rdi` | 関数の**第1引数** |
| `rsi` | 関数の**第2引数** |
| `rdx` | 関数の**第3引数** |
| `rcx` | 関数の**第4引数** |
| `r8`, `r9` | 関数の第5, 第6引数 |
| `rbp` | **ベースポインタ**。現在の関数のスタックフレームの「基準点」を指す |
| `rsp` | **スタックポインタ**。スタックの「今の最先端(一番上)」を指す |

ここで重要な発見があります。`rdi`, `rsi`, `rdx`, `rcx`が「第1, 2, 3, 4引数」に使われるという規則は、まさにC言語の関数呼び出し規約(**System V AMD64 ABI**という取り決め)そのものです。つまりあなたがこれまで「関数の第○引数」と呼んできたものが、アセンブリレベルでは「特定のレジスタに値を入れておく」という物理的な操作に対応しています。

また、`rax`, `eax`, `ax`, `al`のように**同じレジスタでも呼び方が変わる**ことがあります。これは「同じ物理的な記憶場所を、どれだけの幅(64/32/16/8ビット)で見るか」の違いです。

```
rax (64bit) ┌────────────────────────────────┐
eax (32bit)                     ┌──────────────┐
ax  (16bit)                                 ┌──────┐
al  (8bit)                                       ┌──┐
```

## 基本命令の語彙

| 命令 | 意味 |
|---|---|
| `mov src, dst` | srcの値をdstにコピーする |
| `lea dst, [addr]` | **アドレス計算の結果**(値そのものではない)をdstに入れる。「そこにあるデータ」ではなく「そこの番地」を取得するイメージで、C言語の`&`に近い |
| `push reg` | スタックにregの値を積む(同時に`rsp`が減る) |
| `pop reg` | スタックからregに値を取り出す(同時に`rsp`が増える) |
| `call func` | 関数funcを呼び出す(戻り先のアドレスを自動でスタックに積んでから飛ぶ) |
| `ret` | 呼び出し元に戻る(スタックに積まれた戻り先アドレスを使う) |
| `cmp a, b` | aとbを比較する(結果は「フラグ」という内部状態に記録されるだけで、レジスタは変わらない) |
| `test a, b` | aとbのAND演算を行い、結果が0かどうかだけをフラグに記録する(`cmp $0, x`と似た使われ方をする) |
| `jmp label` | 無条件でlabelにジャンプ(飛ぶ) |
| `jns label` | 直前の比較結果が「負でなければ」ジャンプ(`j`ump `n`ot `s`ign) |
| `je label` | 直前の比較結果が「等しければ」ジャンプ(`j`ump `e`qual) |
| `xor a, a` | 自分自身とXORを取ると必ず0になる。「0を代入する」ことを高速に行うための慣用句 |
| `add`, `sub` | 足し算・引き算 |

## アドレス表記 `-1104(%rbp)` について

これが今回のコードで頻出する書き方です。

```asm
-1104(%rbp)
```

これは「`rbp`レジスタの値から1104を引いたアドレス**にあるメモリの中身**」を意味します。以前学んだ通り、C言語のローカル変数はスタック上に確保されますが、`rbp`が「このスタックフレームの基準点」を指しているため、そこから「マイナス何バイト」という形で、各ローカル変数(`server_fd`, `client_addr`など)がどこに配置されているかが表現されます。

---
ここまでの語彙で、今回添付しているアセンブリの大部分は読み解けます。

## 解説