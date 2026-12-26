# Protocols and Servers 2｜OSCP学習ノート

> 対象：TryHackMe「Protocols and Servers 2」Task 1〜7  
> 目的：平文通信のリスク、スニッフィング、MITM、認証攻撃と、TLS・SSHによる防御を理解する。  
> コマンド例は、**所有または明示的に許可された検証環境**でのみ使用する。

## 目次

1. [全体像：CIA・DADとプロトコル](#1-全体像ciadadとプロトコル)
2. [Sniffing Attack：パケット盗聴](#2-sniffing-attackパケット盗聴)
3. [MITM Attack：中間者攻撃](#3-mitm-attack中間者攻撃)
4. [SSL/TLS：通信の暗号化](#4-ssltls通信の暗号化)
5. [SSH：安全なリモートアクセス](#5-ssh安全なリモートアクセス)
6. [Password Attacks：認証攻撃](#6-password-attacks認証攻撃)
7. [プロトコル・ポート早見表](#7-プロトコルポート早見表)
8. [ツール・コマンド早見表](#8-ツールコマンド早見表)
9. [OSCP学習で重要なポイント](#9-oscp学習で重要なポイント)
10. [今回の学習内容の整理・復習チェックリスト](#10-今回の学習内容の整理復習チェックリスト)

---

# 1. 全体像：CIA・DADとプロトコル

## 概要

Telnet、HTTP、FTP、SMTP、POP3、IMAPの従来の平文通信では、通信経路にアクセスできる第三者がメッセージや認証情報を読み取れる場合がある。**暗号化だけでなく、通信相手の認証と改ざん検出**が重要である。

| CIA（守る性質） | 意味 | 対応するDAD（侵害） | 典型例 |
|---|---|---|---|
| Confidentiality（機密性） | 許可された相手だけが読める | Disclosure（漏洩） | 平文パスワードの盗聴 |
| Integrity（完全性） | データが不正に変更されない | Alteration（改ざん） | MITMによる送金指示の変更 |
| Availability（可用性） | 必要なときに利用できる | Destruction（破壊） | DoSによるサービス停止 |

脆弱性の存在と、実際に悪用されて被害が生じることは区別する。RCEは遠隔コード実行、DoSはサービスの可用性を妨げる攻撃に関連する。

## 代表的な攻撃の違い

| 攻撃 | 主な仕組み | 影響 | 主な対策 |
|---|---|---|---|
| Sniffing（スニッフィング） | 通信パケットを取得・分析 | 情報漏洩 | TLS/SSHによる暗号化 |
| MITM（中間者攻撃） | 通信経路に介入し傍受・改ざん | 機密性・完全性の侵害 | 証明書検証、TLS、HSTS |
| Password Attack（パスワード攻撃） | 認証情報を推測・再利用 | 不正ログイン | MFA、レート制限、強い認証 |

---

# 2. Sniffing Attack：パケット盗聴

## 概要・仕組み

**スニッフィング（Sniffing）**はネットワークパケットをキャプチャして通信内容を分析する行為。平文POP3の`USER`/`PASS`、HTTPの一部のリクエスト、FTPの認証情報などが見える可能性がある。ただし、**同じネットワークに接続しているだけで必ず他端末の全通信を見られるわけではない**。ミラーポート、通信経路上の位置、無線環境、MITMなど、対象通信へのアクセスが必要となる。

現代でも、レガシーシステム、暗号化されていない社内通信、IoT、設定不備、無線ネットワーク、暗号化のダウングレード後に問題となる。

## 主要ツール

- **tcpdump**：軽量なCLIキャプチャツール。
- **Wireshark**：GUIによるフィルタ・プロトコル解析。
- **TShark**：Wireshark系のCLI解析ツール。
- **tcpflow**：TCPストリームの再構築。
- **ngrep**：通信内のパターン検索。
- **NetworkMiner**：キャプチャデータからのファイル・画像抽出。

## 実行コマンド（許可された演習ネットワーク）

```bash
# POP3の通信をASCIIで表示
sudo tcpdump port 110 -A

# 特定ホストとの送受信を表示
sudo tcpdump host 10.20.30.148 -A

# HTTPの通信を表示
sudo tcpdump port 80 -A

# FTP制御接続を表示
sudo tcpdump port 21 -A

# パケットを保存（インターフェースやフィルタは環境に応じて指定）
sudo tcpdump -w capture.pcap

# 保存ファイルをASCIIで読み出す
tcpdump -r capture.pcap -A
```

| オプション | 意味 |
|---|---|
| `port 110` | 送信元または宛先ポート110に絞る |
| `host IP` | 指定IPとの通信に絞る |
| `-A` | パケット内容をASCII表示 |
| `-w` | 生パケットをPCAPに保存 |
| `-r` | 保存したPCAPを読み込む |

## 実行結果と意味

教材のPOP3キャプチャの重要部分：

```text
09:05:15.132861 IP 10.20.30.1.58386 > 10.20.30.148.pop3: Flags [P.], seq 1:13, ack 19, length 12
...USER frank

09:05:15.133610 IP 10.20.30.148.pop3 > 10.20.30.1.58386: Flags [P.], seq 19:43, ack 13, length 24
...+OK Password required.

09:05:22.852695 IP 10.20.30.1.58386 > 10.20.30.148.pop3: Flags [P.], seq 13:28, ack 43, length 15
...PASS D2xc9CgD
```

- `10.20.30.1.58386 > 10.20.30.148.pop3`：クライアントの一時ポートからPOP3サーバーへ送信。
- `USER frank`：ユーザー名が平文で送信されている。
- `+OK Password required.`：サーバーがパスワードを要求。
- `PASS D2xc9CgD`：演習例のパスワードが別パケットに平文で存在。
- `Flags [P.]`：TCPのPSH/ACKフラグ。**認証成功を示す印ではない**。

## 防御

TLSで通信を暗号化することが基本。さらにネットワークセグメンテーション、暗号化トンネル、802.1Xによる接続認証、ARPスプーフィングの監視、内部ネットワークも信用しないゼロトラストの考え方を組み合わせる。

---

# 3. MITM Attack：中間者攻撃

## 概要・動作原理

**MITM（Man-in-the-Middle）**は、AがBと通信していると思っている間に攻撃者Eが介在する攻撃。例えばAの「20ドルを送金」という指示が、Bへ届く前に書き換えられる。**盗聴だけでなく、メッセージの真正性（Authenticity）・完全性（Integrity）が失われる**点が重要。

## 代表的な通信誘導技術

| 手法 | 仕組み | 主な範囲 |
|---|---|---|
| ARP Spoofing | 偽のARP応答でIPと攻撃者MACを関連付ける | 同一LAN |
| DNS Spoofing | 偽のDNS応答で別サーバーへ誘導 | 名前解決 |
| Rogue Access Point | 正規に見せかけた無線APへ接続させる | Wi-Fi |
| BGP Hijacking | 偽の経路広報でトラフィックを誘導 | インターネット経路 |

## 関連ツール

- **Bettercap**：ARP/DNSスプーフィング、プロキシ、ネットワーク調査。
- **Ettercap**：LAN向けの古典的MITMツール。
- **mitmproxy**：HTTP/HTTPS通信の検査・変更に利用する対話型プロキシ。
- **Responder**：Windows環境のLLMNR/NBT-NS名前解決への応答を利用した認証情報の取得に関連する。Active Directory内部評価で重要。

## 暗号化通信に対する攻撃と防御

- **SSL Stripping**：HTTPSを使うべき通信をHTTPにダウングレードさせる。
- **偽証明書**：無効な証明書をユーザーが受け入れる、またはCAの信頼が侵害されると危険。
- **HSTS**：ブラウザにHTTPS接続を要求。Preloadは初回接続からの保護に役立つ。
- **Certificate Transparency（CT）**：証明書発行の公開ログによる不正発行の検出支援。
- **Certificate Pinning**：アプリが期待する証明書や公開鍵を制限。ただし鍵・証明書更新が複雑。
- **DANE**：DNSSECを利用してDNS上の証明書情報と結び付ける。

**重要：暗号化だけでは相手の正当性は保証されない。** TLSの証明書検証や正しい認証が必要。証明書警告の無視、検証不備、平文通信、侵害されたCA、古いシステムなどではMITMの危険が残る。

---

# 4. SSL/TLS：通信の暗号化

## 概要・歴史

SSLはWeb上の決済などを安全にするために登場。Netscapeは1994年にSSLを導入し、SSL 3.0は1996年、TLS 1.0は1999年に登場した。

| バージョン | 状態 |
|---|---|
| SSL 2.0 / 3.0 | 廃止・使用すべきでない |
| TLS 1.0 / 1.1 | 非推奨・現代的な設定では無効化 |
| TLS 1.2 | 適切な暗号スイートで安全に利用可能 |
| TLS 1.3 | 新しい暗号設計、短いハンドシェイク、前方秘匿性 |

OSIモデルではプレゼンテーション層の暗号化として説明されることがあるが、**実装上TLSはアプリケーションとトランスポートの間でデータを保護**する。なおHTTPSの説明で示す「TCP→TLS→HTTP」は典型的なHTTP/1.1・HTTP/2のモデルであり、HTTP/3はQUICを利用する。

## Implicit TLSとSTARTTLS

| 方式 | 動作 | 例 | 注意 |
|---|---|---|---|
| Implicit TLS | 接続開始直後からTLS | HTTPS 443、IMAPS 993 | 暗号化を前提に接続 |
| STARTTLS | 平文で接続後、TLSへ切り替え | SMTP Submission 587 | TLS必須設定がないとダウングレードに注意 |

DNS通信の暗号化には**DoT（DNS over TLS、通常853）**と**DoH（DNS over HTTPS、通常443）**がある。DNS問い合わせ内容の盗聴を防ぐが、アクセス先に関する全てのメタデータを隠すわけではない。

## HTTPSとTLSハンドシェイク

HTTPの基本的な流れは「TCP接続→HTTPリクエスト」。HTTPS（TCP利用時）は「TCP接続→TLSハンドシェイク→暗号化されたHTTPリクエスト」。

TLS 1.2の簡略化したハンドシェイク：

1. **ClientHello**：対応TLSバージョン、暗号スイート、乱数を提示。
2. **ServerHello**：選択したパラメータを通知。証明書などは後続のハンドシェイクメッセージで送信。
3. **Key Exchange**：共有するセッション鍵の生成に必要な情報を交換。
4. **Finished**：ハンドシェイクの整合性を確認し、暗号化通信へ移行。

TLS 1.3では通常**1-RTT**でハンドシェイクを完了でき、再接続時には**0-RTT**も可能。ただし0-RTTにはリプレイ攻撃などの注意点がある。**Forward Secrecy（前方秘匿性）**は、後でサーバーの長期秘密鍵が漏れても、適切な鍵交換を用いた過去の通信が直ちに復号されない性質。

## 証明書と信頼

証明書では主に**接続先ホスト名、発行者（CA）、有効期間、署名、信頼の連鎖**を確認する。Webサイトへの接続では、証明書の名前が接続先と一致し、信頼できるCAへつながることが重要。

- **Let's Encrypt**：自動化された無料のTLS証明書を提供。
- **Certificate Transparency**：発行証明書の監査可能な公開ログ。
- **短期証明書**：失効・鍵漏洩時の影響期間を短縮する狙い。
- **ACME / Certbot**：証明書の発行・更新の自動化。

## TLS設定の評価

| ツール | 主な用途 |
|---|---|
| `testssl.sh` | 対応バージョン、暗号スイート、既知の設定問題 |
| `sslyze` | SSL/TLS設定の自動解析 |
| SSL Labs | 公開HTTPSサーバーのWebベース診断 |
| Nmap `ssl-enum-ciphers` | サポートされる暗号スイートの列挙 |

```bash
# 許可された対象のTLS暗号スイートを確認
nmap --script ssl-enum-ciphers -p 443 <target>
```

確認点：TLS 1.0/1.1、弱い暗号、前方秘匿性の欠如、期限切れや不一致などの証明書問題。

---

# 5. SSH：安全なリモートアクセス

## 概要

**SSH（Secure Shell）**はリモート操作、コマンド実行、ファイル転送を暗号化する。通常TCP **22番**。Telnetと異なり、通信の暗号化、改ざん検出、ホスト認証を提供する。

## 認証方式

| 方式 | 説明 | 注意 |
|---|---|---|
| パスワード | 暗号化された接続内でパスワード認証 | 弱いパスワードは推測され得る |
| 公開鍵 | サーバーに公開鍵、クライアントに秘密鍵 | 秘密鍵を外部へ送らない |
| SSH証明書 | SSH CAがユーザー・ホスト鍵に署名 | 大規模管理に適する |
| MFA | 鍵とワンタイムコードなどを組み合わせる | 追加の認証要素 |

## 実行コマンド

```bash
# 基本接続
ssh mark@MACHINE_IP

# 非標準ポート
ssh -p 2222 mark@MACHINE_IP

# 特定の秘密鍵
ssh -i ~/.ssh/custom_key mark@MACHINE_IP

# 踏み台経由
ssh -J bastion.example.com mark@internal-server

# ローカルポート転送
ssh -L 8080:localhost:80 mark@MACHINE_IP

# 動的転送（ローカルSOCKS）
ssh -D 9050 mark@MACHINE_IP

# リモートで単一コマンド実行
ssh mark@MACHINE_IP "cat /etc/passwd"
```

| オプション | 役割 |
|---|---|
| `-p` | SSHサーバーの接続ポート |
| `-i` | 認証に使う秘密鍵 |
| `-J` | Jump Hostを経由 |
| `-L` | ローカルポートからリモート側サービスへ転送 |
| `-D` | ローカルSOCKSプロキシを開く |

**補足：** `-L 8080:localhost:80`の`localhost:80`は、SSH接続先から見たローカルホストの80番ポートを指す。

## 実行結果と意味

```text
user@TryHackMe$ ssh mark@MACHINE_IP
mark@MACHINE_IP's password: XBtc49AB
Last login: Mon Sep 20 13:53:17 2021
mark@debian8:~$
```

`mark@debian8:~$`はリモート側のシェルプロンプト。SSH認証に成功したことを示す。実際のパスワード入力は通常画面に表示されない（教材の行は説明用）。

## ホスト鍵の検証

初回接続時には、次のような警告が表示される。

```text
The authenticity of host 'MACHINE_IP' can't be established.
ED25519 key fingerprint is SHA256:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.
Are you sure you want to continue connecting (yes/no/[fingerprint])?
```

接続先管理者や信頼できる別経路でフィンガープリントを照合する。承認したホスト鍵は通常`~/.ssh/known_hosts`に記録される。予期しない変更はMITMの可能性もあるため、無条件に削除・再承認しない。

## SSH鍵の生成・登録

```bash
# Ed25519鍵（現代的な推奨）
ssh-keygen -t ed25519 -C "your_email@example.com"

# Ed25519非対応の環境向けRSA鍵
ssh-keygen -t rsa -b 4096 -C "your_email@example.com"

# 公開鍵をリモートのauthorized_keysへ登録
ssh-copy-id mark@MACHINE_IP
```

- 秘密鍵：`~/.ssh/id_ed25519`（または`id_rsa`）。**厳重に保護し、パスフレーズを設定**。
- 公開鍵：`~/.ssh/id_ed25519.pub`。共有可能。
- サーバー側の登録先：`~/.ssh/authorized_keys`。
- `known_hosts`は**接続先サーバーの身元を記録**、`authorized_keys`は**ログインを許可するユーザー公開鍵を登録**。役割が異なる。

## SSH設定ファイル

`~/.ssh/config`に接続先の別名と設定を保存できる。

```sshconfig
Host webserver
    HostName MACHINE_IP
    User mark
    Port 22
    IdentityFile ~/.ssh/id_ed25519

Host internal
    HostName 10.10.10.50
    User admin
    ProxyJump bastion.example.com
```

以後`ssh webserver`で接続できる。

## 安全なファイル転送

```bash
# SFTPの対話型接続
sftp mark@MACHINE_IP

# リモートからローカルへ
scp mark@MACHINE_IP:/home/mark/archive.tar.gz ~/

# ローカルからリモートへ
scp backup.tar.bz2 mark@MACHINE_IP:/home/mark/

# SSH経由でディレクトリ同期
rsync -avz -e ssh /local/directory/ mark@MACHINE_IP:/remote/directory/
```

SCP転送の教材例：

```text
user@TryHackMe$ scp document.txt mark@MACHINE_IP:/home/mark
mark@MACHINE_IP's password:
document.txt    100% 1997KB 70.4MB/s 00:00
```

`100%`は転送完了、`1997KB`は転送サイズ、`70.4MB/s`は表示上の転送速度。**現代のOpenSSHの`scp`コマンドは通常SFTPプロトコルを内部で使う**ため、`scp`コマンド自体が全面的に廃止されたという理解は不正確。旧来のSCPプロトコルとは区別する。

| 方式 | 基盤 | 用途 |
|---|---|---|
| SFTP | SSH（通常22） | 対話型ファイル操作・転送 |
| FTPS | FTP + TLS（Implicitなら通常990） | TLSによるFTP保護 |
| SCP | SSH（通常22） | シンプルなファイルコピー |
| rsync over SSH | SSH | 差分転送・ディレクトリ同期 |

## SSH Hardening（強化）

サーバー設定ファイルは通常`/etc/ssh/sshd_config`。

```text
PasswordAuthentication no
PermitRootLogin no
```

公開鍵認証を動作確認してからパスワード認証を無効化する。`AllowUsers`/`AllowGroups`でログイン対象を制限し、fail2banなどで失敗試行を抑制する。`KexAlgorithms`、`Ciphers`、`MACs`で安全な暗号方式を選ぶ。ポート変更は自動スキャンのノイズ軽減にはなるが、本質的な防御ではない。

---

# 6. Password Attacks：認証攻撃

## 認証の基本

認証（Authentication）は本人であることの証明。要素は**知識（パスワード/PIN）**、**所有（端末/セキュリティキー）**、**生体（指紋/顔）**に分類される。複数の異なる要素を組み合わせるのがMFA。

## POP3認証の教材例

```text
pentester@TryHackMe$ telnet 10.49.138.64 110
Trying 10.49.138.64...
Connected to 10.49.138.64.
Escape character is '^]'.
+OK 10.49.138.64 Mail Server POP3 Wed, 15 Sep 2021 11:05:34 +0300
USER frank
+OK frank
PASS D2xc9CgD
+OK 1 messages (179) octets
STAT
+OK 1 179
LIST
+OK 1 messages (179) octets
1 179
.
RETR 1
+OK
From: Mail Server
To: Frank
subject: Sending email with Telnet
Hello Frank,
I am just writing to say hi!
.
QUIT
+OK 10.49.138.64 closing connection
Connection closed by foreign host.
```

- `USER`/`PASS`：平文の認証情報。
- `+OK 1 messages (179) octets`：認証成功後に1件のメールがある。
- `STAT`：件数と合計サイズ、`LIST`：一覧、`RETR 1`：1件目の本文、`QUIT`：切断。

## パスワード攻撃の分類

| 攻撃 | 仕組み | 注意点 |
|---|---|---|
| Password Guessing | 個人情報などから推測 | SNS情報が手掛かりになる |
| Dictionary Attack | 辞書・ワードリストの候補を試す | よくある単語・変形に弱い |
| Brute Force | 文字の全組み合わせを試す | 長さと文字集合で探索空間が増える |
| Credential Stuffing | 漏洩したID/パスワードの組を別サービスで再利用 | パスワード使い回しが問題 |
| Password Spraying | 少数のよくあるパスワードを多数のアカウントで試す | 単一アカウントのロックアウトだけでは不十分 |
| Hybrid Attack | 辞書語に年号・置換・記号などを組み合わせる | 予測しやすいパターンに弱い |

弱いパスワード例には`123456`、`password`、`qwerty`、`Welcome1`、季節名＋年号などがある。2013年のAdobe漏洩例やRockYouのリストは、実際に使われた弱いパスワードの危険性を示す。

## ワードリスト

- **RockYou**：`/usr/share/wordlists/rockyou.txt`
- **SecLists**：多くの環境では`/usr/share/seclists/`
- **CrackStation**：パスワード解析向けのリスト。
- **漏洩データ集**：実際の流出認証情報を含むことがある。取り扱いには法令・権限・プライバシー上の注意が必要。

## THC Hydraの基本

HydraはFTP、SSH、POP3、IMAP、SMTP、HTTP関連の認証強度を、**許可された環境で**テストするためのツール。

```bash
# 基本構文
hydra -l username -P wordlist.txt server service

# TryHackMe演習のFTP例
hydra -l mark -P /usr/share/wordlists/rockyou.txt 10.49.138.64 ftp

# 同等のURL形式
hydra -l mark -P /usr/share/wordlists/rockyou.txt ftp://10.49.138.64

# SSH例
hydra -l frank -P /usr/share/wordlists/rockyou.txt 10.49.138.64 ssh

# IMAP例
hydra -l lazie -P /usr/share/wordlists/rockyou.txt 10.49.138.64 imap

# ユーザー名・パスワードの候補一覧を使用
hydra -L users.txt -P passwords.txt 10.49.138.64 ssh
```

| オプション | 意味 |
|---|---|
| `-l` | 単一ユーザー名 |
| `-L` | ユーザー名ファイル |
| `-p` | 単一パスワード |
| `-P` | パスワード候補ファイル |
| `-s` | 非標準ポート |
| `-V` / `-vV` | 試行を詳細表示 |
| `-t n` | 並列接続数 |
| `-d` | デバッグ出力 |
| `-f` | 最初の成功で停止 |
| `-w n` | 接続応答の待機に関する設定（詳細は利用バージョンのヘルプ参照） |

演習では成功後に`Ctrl+C`で終了できる。大量の試行はアカウントロック、負荷、監視アラートを引き起こし得る。

## ほかのツール

| ツール | 用途 |
|---|---|
| Medusa / Ncrack | ネットワークサービスの認証テスト |
| CrackMapExec / NetExec | Windows・Active Directoryの認証評価 |
| Burp Suite Intruder | Webログインフォームのテスト |
| Hashcat / John the Ripper | 取得済みハッシュの**オフライン**解析 |

オンライン認証試行は対象サービスへのアクセスを伴う。一方、オフライン解析は手元のハッシュに対して行う。両者の検知・制限・速度の条件は異なる。

## 防御

- **長く、推測されにくいパスワード**を使い、漏洩済みパスワードを拒否する。
- **アカウントロックアウト**と**レート制限**を適切に組み合わせる（ロックアウトの悪用によるDoSにも注意）。
- **指数バックオフ、CAPTCHA、行動分析、IPベース制御**で自動化された認証試行を抑える。
- **MFA**を有効化する。SMSよりフィッシング耐性のある方式を優先する。
- **Passkeys（FIDO2/WebAuthn）**、ハードウェアセキュリティキー、証明書ベース認証などを検討する。
- **Have I Been Pwned**等の漏洩パスワード照合を活用する。
- NIST SP 800-63Bの考え方として、機械的な定期変更より、十分な長さ・漏洩確認・侵害時の変更を重視する。

---

# 7. プロトコル・ポート早見表

| プロトコル | TCPポート | 用途 | 通信の扱い |
|---|---:|---|---|
| FTP | 21 | ファイル転送 | 従来は平文 |
| FTPS（Implicit） | 990 | ファイル転送 | TLS |
| HTTP | 80 | Web | 平文 |
| HTTPS | 443 | Web | TLS（一般的なTCP利用時） |
| IMAP | 143 | メール取得・管理 | 平文またはSTARTTLS |
| IMAPS | 993 | メール取得・管理 | Implicit TLS |
| POP3 | 110 | メール取得 | 平文またはSTARTTLS |
| POP3S | 995 | メール取得 | Implicit TLS |
| SFTP | 22 | ファイル転送 | SSH |
| SMTP | 25 | メール転送 | 平文またはSTARTTLS |
| SMTP Submission | 587 | メール投稿 | 通常STARTTLS |
| SMTPS / Submission | 465 | メール投稿 | Implicit TLS |
| SSH | 22 | リモート操作・転送 | SSH暗号化 |
| Telnet | 23 | リモート操作 | 平文 |
| DNS over TLS | 853 | DNS問い合わせ | TLS |
| DNS over HTTPS | 443 | DNS問い合わせ | HTTPS |

**注意：** ポート番号だけで暗号化の有無を断定しない。設定や実際のハンドシェイクを確認する。SFTPはSSHベース、FTPSはFTP＋TLSであり、別プロトコル。

---

# 8. ツール・コマンド早見表

| 目的 | コマンド例 |
|---|---|
| POP3通信の観察 | `sudo tcpdump port 110 -A` |
| パケット保存 | `sudo tcpdump -w capture.pcap` |
| PCAPの読込 | `tcpdump -r capture.pcap -A` |
| TLS暗号スイート確認 | `nmap --script ssl-enum-ciphers -p 443 <target>` |
| SSH接続 | `ssh user@IP` |
| SSH秘密鍵指定 | `ssh -i private_key user@IP` |
| SSH鍵生成 | `ssh-keygen -t ed25519` |
| 公開鍵登録 | `ssh-copy-id user@IP` |
| SSH踏み台 | `ssh -J bastion user@internal` |
| ローカル転送 | `ssh -L 8080:localhost:80 user@IP` |
| SOCKSプロキシ | `ssh -D 9050 user@IP` |
| SFTP | `sftp user@IP` |
| SCPアップロード | `scp file.txt user@IP:/tmp/` |
| rsync over SSH | `rsync -avz -e ssh source/ user@IP:dest/` |
| Hydra基本形 | `hydra -l username -P wordlist.txt server service` |

---

# 9. OSCP学習で重要なポイント

## ① 技術の重要事項

1. **平文プロトコルを見つけたら、通信内容と認証方式のリスクを考える。**
2. **SniffingとMITMを区別**する。前者は取得・分析、後者は通信への介入と改ざんも可能。
3. **TLSの証明書検証とSSHのホスト鍵検証**は、暗号化に加えて通信相手を確認するために必要。
4. **SSHの鍵認証とポートフォワーディング**はリモート管理・検証環境で重要。
5. **Hydraの認証テストとHashcat/Johnのオフライン解析**は目的が異なる。

## ② 覚えておくべきコマンドとオプション

- tcpdump：`-A`、`-w`、`-r`、`host`、`port`。
- SSH：`-p`、`-i`、`-J`、`-L`、`-D`。
- Hydra：`-l`/`-L`、`-p`/`-P`、`-s`、`-t`、`-f`。
- Nmap：`--script ssl-enum-ciphers`。

## ③ 試験対策として理解したい動作原理

- POP3の`USER`/`PASS`が暗号化なしで見える理由。
- ARPとDNSの名前・アドレス対応関係を偽装すると通信が誤誘導される理由。
- TLSハンドシェイクで暗号方式・鍵を合意し、証明書でサーバーを検証する理由。
- SSHで秘密鍵を送らずに認証できる理由。
- レート制限とMFAがパスワード攻撃の成功可能性を下げる理由。

## ④ 間違えやすいポイント

- `known_hosts`は**接続先のホスト鍵**、`authorized_keys`は**ログイン許可する公開鍵**。
- `-l`と`-L`、`-p`と`-P`は区別する。
- **STARTTLSは接続開始から暗号化される方式ではない**。暗号化必須の設定が重要。
- **SFTP≠FTPS**。
- **ポート変更は強力なセキュリティ対策ではない**。
- HTTPSでも証明書警告の無視や不適切な検証は危険。

## ⑤ 関連技術との比較

| 比較 | 違い |
|---|---|
| HTTP / HTTPS | HTTPSはTLSでHTTPを保護 |
| Telnet / SSH | SSHは暗号化・ホスト認証・完全性保護を提供 |
| FTP / FTPS / SFTP | 平文FTP / FTP＋TLS / SSHベースの転送 |
| Implicit TLS / STARTTLS | 最初からTLS / 平文接続後にTLSへ切替 |
| Brute Force / Password Spraying | 1対象に多数の候補 / 多数の対象に少数の候補 |
| Sniffing / MITM | 受動的な観察中心 / 通信経路への能動的介入 |

---

# 10. 今回の学習内容の整理・復習チェックリスト

## 重要概念

**CIA・DAD、Cleartext、Packet Capture、ARP/DNS Spoofing、MITM、TLS、HSTS、CA/PKI、SSH、Host Key、Public Key Authentication、Port Forwarding、MFA、Credential Stuffing、Password Spraying**。

## 復習チェックリスト

- [ ] CIAとDADの対応を説明できる。
- [ ] Sniffing、MITM、Password Attackの違いを説明できる。
- [ ] POP3の`USER`/`PASS`が平文で読める実行結果を説明できる。
- [ ] tcpdumpの`-A`、`-w`、`-r`の違いを説明できる。
- [ ] ARP SpoofingとDNS Spoofingの違いを説明できる。
- [ ] HSTS、証明書検証、CT、Pinningの目的を説明できる。
- [ ] TLS 1.2とTLS 1.3の主な違いを説明できる。
- [ ] Implicit TLSとSTARTTLSを区別できる。
- [ ] HTTP/HTTPS、FTP/FTPS/SFTP、Telnet/SSHを比較できる。
- [ ] 主要なTCPポート番号を把握している。
- [ ] SSHの秘密鍵、公開鍵、`authorized_keys`、`known_hosts`の役割を説明できる。
- [ ] SSHの`-J`、`-L`、`-D`の用途を説明できる。
- [ ] SFTP、SCP、rsyncの使い分けを説明できる。
- [ ] Hydraの`-l`/`-L`、`-p`/`-P`を区別できる。
- [ ] Brute Force、Dictionary、Stuffing、Spraying、Hybridの違いを説明できる。
- [ ] パスワード対策を複数組み合わせて提案できる。
- [ ] TLSやSSHの設定を評価する際の確認項目を説明できる。

## 防御チェックリスト

- [ ] TLS 1.2/1.3と強い暗号スイートを使用。
- [ ] 不要な平文サービスを無効化・隔離。
- [ ] SSHの鍵認証とrootログイン制限を検討。
- [ ] パスワード漏洩チェック、レート制限、MFAを導入。
- [ ] セグメンテーションと通信暗号化を適用。
- [ ] TLS証明書の検証とWebのHSTSを確認。
- [ ] ログと認証異常の監視を行う。

---

## 原文と補足の扱い

本ノートは、この会話で提供されたTryHackMe「Protocols and Servers 2」の英文（Task 1〜7）と日本語訳を基に統合・再構成した学習ノート。**「補足」「注意」等の記述は理解を助けるための技術的注記**であり、教材の原文そのものとは区別している。教材中のIPアドレス・ユーザー名・サンプルパスワードは演習例であり、実際の稼働環境の情報とは限らない。
