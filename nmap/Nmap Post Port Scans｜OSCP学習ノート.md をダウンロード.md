# Nmap Post Port Scans：OSCP学習ノート

> 対象：TryHackMe「Nmap Post Port Scans」／Introduction to Network Security  
> 目的：開放ポートの発見後に、サービス・OS・経路・NSEを調査し、結果を再利用可能な形で記録する。  
> **注記**：教材の実習IPは環境によって変わる。以下の `TARGET_IP` は実際のAttackBoxに表示されたIPへ置換する。記載した出力は教材中の例であり、現在の実機結果ではない。

## 目次

1. [全体像と調査の流れ](#1-全体像と調査の流れ)
2. [サービス・バージョン検出](#2-サービスバージョン検出-service-detection)
3. [OS検出](#3-os検出-os-detection)
4. [Traceroute](#4-tracerouteネットワーク経路の追跡)
5. [Nmap Scripting Engine](#5-nmap-scripting-engine-nse)
6. [スキャン結果の保存と検索](#6-スキャン結果の保存と検索)
7. [OSCP向け実践ワークフロー](#7-oscp向け実践ワークフロー)
8. [実習問題と解法](#8-実習問題と解法)
9. [OSCP学習で重要なポイント](#9-oscp学習で重要なポイント)
10. [コマンド早見表](#10-コマンド早見表)
11. [復習チェックリスト](#11-復習チェックリスト)

---

# 1. 全体像と調査の流れ

このルームはNmapシリーズの最終回。前のルームで学習したホスト発見・基本/高度なポートスキャンを受け、**開放ポートを発見した後に何を調べるか**を扱う。

1. ポートが開いているか確認する。
2. `-sV`でサービスとバージョンを調査する。
3. `-O`でOSを推定し、`--traceroute`で経路を確認する。
4. `-sC`や`--script`でサービス固有の追加情報を得る。
5. `-oA`などで記録し、後から根拠を確認できるようにする。

**判断の原則**：開放ポート番号だけでサービスや脆弱性を断定しない。バナー、プロトコル応答、設定、実際の検証結果を照合する。許可された演習対象だけを調査する。

# 2. サービス・バージョン検出（Service Detection）

## 概要と動作原理

`-sV` は開放ポート上のサービスとバージョンを識別するため、サービスに接続してプローブを送り、返ってくる応答やバナーを解析する。ポート22ならSSHと推測できるが、**ポート番号による推測**と**サービスから得た証拠**は異なる。`VERSION`列も検出・推定結果であり、必ずしも完全に正確ではない。

TCP SYNスキャン `-sS` はポート判定段階では通常3-way handshakeを完了しない。一方、`-sV`のサービス調査では接続を確立して通信することがある。**`-sS -sV`は併用可能**であり、「`-sV`を付けると`-sS`自体が使えない」は誤り。

## コマンドと検出強度

```bash
sudo nmap -sV TARGET_IP
sudo nmap -sV --version-light TARGET_IP
sudo nmap -sV --version-all TARGET_IP
sudo nmap -sV --version-intensity 5 TARGET_IP
sudo nmap -sS -sV TARGET_IP
```

| オプション | 意味 |
|---|---|
| `-sV` | サービス/バージョンを検出 |
| `--version-intensity 0..9` | プローブの強度を指定（0が軽量、9が最大） |
| `--version-light` | 強度2。可能性の高いプローブを優先 |
| `--version-all` | 強度9。利用可能なプローブを広く試す |
| `-sS` | TCP SYNによるポートスキャン。通常は権限が必要 |

## 実行結果例と読み方

教材の例：

```text
PORT    STATE SERVICE  VERSION
22/tcp  open  ssh      OpenSSH 9.2p1 Debian 2+deb12u3 (protocol 2.0)
25/tcp  open  smtp     Postfix smtpd
80/tcp  open  http     nginx 1.22.1
110/tcp open  pop3     Dovecot pop3d
111/tcp open  rpcbind
143/tcp open  imap     Dovecot imapd
993/tcp open  ssl/imap Dovecot imapd
995/tcp open  ssl/pop3 Dovecot pop3d
Service Info: Host: debra2.thm.local; OS: Linux; CPE: cpe:/o:linux:linux_kernel
```

- `PORT`：ポート番号とTCP/UDP。`STATE`：open/closed/filtered等。
- `SERVICE`：推定・識別されたサービス名。`VERSION`：ソフトウェアとバージョン等。
- `22/tcp`：SSHとOpenSSHの実装情報。`80/tcp`：nginx 1.22.1。
- `993/995`：TLSで保護されたIMAP/POP3。`111`：rpcbind。
- `Service Info`：ホスト名やOSに関する追加の手掛かり。独立したOSの確定結果ではない。

**実務上の注意**：バージョン表記だけで脆弱性があるとは断定できない。バックポートされた修正や設定差異も考慮する。

# 3. OS検出（OS Detection）

## 仕組み

`-O`（数字0ではなく大文字のO）でOSフィンガープリンティングを有効にする。NmapはTCP/IPスタックの応答特徴を測り、既知の署名と比較する。

```bash
sudo nmap -sS -O TARGET_IP
```

主な手掛かり：

- **TTL（Time to Live）**：ルーターを1台通るごとに通常1減る。典型的な初期値はLinux系64、Windows系128だが、変更可能であり断定材料にはならない。
- **TCPシーケンス番号**：生成・増分などの実装差。
- **TCPウィンドウ、TCPオプション、フラグ応答、ICMP/UDP応答**：OSやカーネルによる差。
- **サービスバナー**：補助的な状況証拠。`-O`のTCP/IPフィンガープリントと区別する。

## 実行結果例

```text
No exact OS matches for host
TCP/IP fingerprint:
OS:SCAN(V=7.98%E=4%D=2/18%OT=22%CT=1...)
OS:SEQ(SP=103%GCD=1%ISR=10B...)
OS:OPS(O1=M210CST11NW7...)
OS:WIN(W1=F4B3...)
OS:ECN(R=Y%DF=Y%T=40...)
OS:T1(R=Y...)
OS:U1(R=Y...)
OS:IE(R=Y...)
Network Distance: 3 hops
```

長いフィンガープリントは抜粋。**`No exact OS matches` は測定失敗と同義ではない**。測定した特徴がデータベースの既知OSと十分一致しなかったことを示す。仮想化、ファイアウォール、クラウドのネットワーク層、中間装置、カーネルのカスタマイズが影響し得る。教材では64-bit Linuxを示唆すると説明するが、これは確定ではない。

# 4. Traceroute（ネットワーク経路の追跡）

```bash
sudo nmap -sS --traceroute TARGET_IP
```

`--traceroute` はターゲットまでのホップ（経由ルーター）を調べる。通常の `traceroute`/Windows `tracert` は低いTTLから増やすのに対し、**Nmapは高いTTLから減らして探索する**。

教材例：

```text
TRACEROUTE (using port 554/tcp)
HOP RTT      ADDRESS
1   ... 2
3   69.89 ms 10.201.118.127
```

- `HOP`：経路上の段数。`RTT`：往復応答時間。`ADDRESS`：応答した機器のIP。
- この例では3ホップ目がターゲット。1〜2ホップ目のアドレスは表示されていない。
- ルーターがICMP Time Exceededを返さない、あるいは途中でフィルタリングされると、経路の一部が見えない。**見えない＝ルーターが存在しない、ではない**。

# 5. Nmap Scripting Engine（NSE）

## 概要

NSEはLuaで書かれたNmapスクリプトを実行する仕組み。Luaを自分で書けなくても既存のスクリプトを利用できる。AttackBoxでの標準的な配置場所は `/usr/share/nmap/scripts`。教材環境には数百のスクリプトがあり、HTTP系だけでも130以上ある例が示される（個数はバージョンで変化）。

```bash
cd /usr/share/nmap/scripts
ls http*
nmap --script-help http-title
less /usr/share/nmap/scripts/http-date.nse
```

## 実行方法

```bash
sudo nmap -sS -sC TARGET_IP
sudo nmap -sS --script=default TARGET_IP
sudo nmap -p 80 --script http-title TARGET_IP
sudo nmap -sS -n --script http-date TARGET_IP
sudo nmap -p 22 --script ssh2-enum-algos TARGET_IP
```

- `-sC` と `--script=default` はデフォルトカテゴリを指定する。
- `--script=NAME` は特定スクリプト。ワイルドカードで複数指定も可能だが、意図せず侵襲的なスクリプトを含めないよう注意。
- `-n` はDNS名前解決を無効化。
- `-p 22` は対象ポートをSSHの22番に限定。

## カテゴリとリスク

| カテゴリ | 用途 | 注意 |
|---|---|---|
| `default` | 標準的な情報収集 | `-sC`と同じ |
| `safe` | 比較的安全な調査 | 無影響の保証ではない |
| `discovery` | DNS名・利用可能な情報の列挙 | 情報の扱いに注意 |
| `auth` | 認証関連の調査 | 認証動作を確認 |
| `version` | バージョン識別 | 追加通信が発生 |
| `vuln` | 脆弱性の検査 | スクリプトごとに影響を確認 |
| `broadcast` | ブロードキャストによる発見 | 対象範囲に注意 |
| `external` | 外部サービス照会 | 情報が第三者に渡る可能性 |
| `malware` | バックドア等の調査 | 検出結果を検証 |
| `brute` | パスワード監査 | アカウントロック・負荷の危険 |
| `dos` | DoS関連の検査 | サービス停止の危険 |
| `exploit` | 脆弱性悪用の試行 | 実行許可と影響確認が必須 |
| `fuzzer` | 異常入力のテスト | クラッシュ等の危険 |
| `intrusive` | 侵襲的な検査 | 明示的な許可が必須 |

1つのスクリプトが複数カテゴリに属することがある。**名前だけで安全性を判断せず、`--script-help`やソースを読む**。信頼できない配布元のスクリプトを不用意に実行しない。

## 出力の読み方

教材のデフォルトスクリプト実行例から抜粋：

```text
22/tcp  open  ssh
| ssh-hostkey:
|   256 a3:dc:d7:6b:7e:a4:4e:fa:af:60:f6:24:78:38:16:9e (ECDSA)
|_  256 3c:e4:c0:5e:03:cb:65:aa:00:ed:29:fd:f1:d3:e6:a2 (ED25519)
80/tcp  open  http
|_http-title: Welcome to nginx on Debian!
```

- `ssh-hostkey`：SSHサーバーの公開ホスト鍵の指紋と種類を表示する。秘密鍵ではない。
- `http-title`：HTTPページのタイトル。デフォルトのnginxページが残っている手掛かり。
- 同じスキャンではSMTPの対応コマンド、TLS証明書のSubject/有効期間、POP3/IMAPの対応機能、rpcbindのプログラム情報も確認できた。

個別スクリプト例：

```text
80/tcp open http
|_http-date: Wed, 18 Feb 2026 09:46:15 GMT; +1h00m00s from local time.
```

`http-date` はHTTPサービスの日時とローカル時刻との差を報告する。ここではサーバー側の時刻がローカルより1時間進んでいると報告されている。

# 6. スキャン結果の保存と検索

## 形式の比較

| オプション | 形式 | 用途 |
|---|---|---|
| `-oN FILE` | Normal（`.nmap`） | 人が読み返す記録 |
| `-oG FILE` | Grepable（`.gnmap`） | `grep`による行単位の検索 |
| `-oX FILE` | XML（`.xml`） | ツール連携・機械処理 |
| `-oA PREFIX` | 上記3種類 | まとめて保存 |

```bash
nmap -oN scan.nmap TARGET_IP
nmap -oG scan.gnmap TARGET_IP
nmap -oX scan.xml TARGET_IP
nmap -oA scan TARGET_IP
cat scan.nmap
grep http scan.gnmap
```

`-oA scan` は `scan.nmap`、`scan.gnmap`、`scan.xml` を生成する。

Normalの検索例：

```text
80/tcp  open  http    nginx 1.6.2
```

Grepableの検索例（原文は1行。以下は説明用抜粋）：

```text
Host: 10.49.185.96  Ports: 22/open/tcp//ssh//OpenSSH 6.7p1 .../, 80/open/tcp//http//nginx 1.6.2/ ...
```

Normalを `grep http` すると一致行にIPが含まれない場合がある。GrepableはホストIPとポート情報が同じ行にまとまるため、複数ホストの結果を検索しやすい。ただし1行が長く、人が読むには不便。**自動処理ではXMLも検討する**。

ファイル命名例：`10.10.10.5_initial`、`10.10.10.5_services`。対象・調査段階が分かる名前を選ぶ。Script Kiddie形式（`-oS`）は実務的な優先度が低いため本ノートでは省略。

# 7. OSCP向け実践ワークフロー

以下は**教材内容を組み合わせた学習用の提案**。許可された対象だけで実行する。

```bash
# 1. 初期スキャンと保存
sudo nmap -sS -oA target_initial TARGET_IP

# 2. サービスとバージョン、標準NSEを調査
sudo nmap -sS -sV -sC -oA target_services TARGET_IP

# 3. 必要に応じてOSと経路を確認
sudo nmap -sS -O --traceroute -oA target_network TARGET_IP

# 4. HTTPが見つかったら関連情報を限定的に確認
sudo nmap -p 80 --script http-title,http-headers TARGET_IP

# 5. SSHの対応アルゴリズムを確認
sudo nmap -p 22 --script ssh2-enum-algos TARGET_IP
```

まとめて有効化する場合：

```bash
sudo nmap -A -oA target_detailed TARGET_IP
```

`-A` は `-sV -O -sC --traceroute` に相当する機能を有効化する。**`-A`自体は全ポートスキャンを意味しない**。必要なポート範囲は別途指定する。調査結果は、サービス名・バージョン・証拠・確信度・次の確認事項に分けて記録する。

# 8. 実習問題と解法

> 回答例は教材の既出情報に基づく。対象IPが変わった場合は、AttackBoxの実行結果を優先する。

## Q1. `http-robots.txt` は何を確認する？

```bash
nmap --script-help http-robots.txt
less /usr/share/nmap/scripts/http-robots.txt.nse
```

`robots.txt`の**Disallowエントリ（クローラーにクロールさせないパス）**を取得・確認する。`robots.txt`の記述はアクセス制御ではないため、秘密の保護手段と混同しない。

## Q2. MS15-034 / CVE-2015-1635 の確認用スクリプト名は？

```bash
ls /usr/share/nmap/scripts/*2015-1635*
nmap --script-help http-vuln-cve2015-1635
```

**`http-vuln-cve2015-1635`**（ファイル名：`http-vuln-cve2015-1635.nse`）。実際の脆弱性検証は対象と影響を確認してから行う。

## Q3. `-sC`で見つかる80/tcpの `http-title` は？

```bash
sudo nmap -sS -sC TARGET_IP
```

教材の表示例では **`Welcome to nginx on Debian!`**。出力の `|_http-title:` 行を確認する。

## Q4. SSH2でSHA2-512を使うサーバーホスト鍵アルゴリズムは？

```bash
sudo nmap -p 22 --script ssh2-enum-algos TARGET_IP
```

`server_host_key_algorithms` の一覧で **`rsa-sha2-512`** を探す。これはアルゴリズム名の候補であり、**対象が実際に対応しているかは実行結果で確認**する。

# 9. OSCP学習で重要なポイント

1. **重要事項**：ポート発見→サービス識別→OS/経路推定→NSEによる補強→証拠保存、という流れを理解する。
2. **コマンド**：`-sV`、`-O`、`--traceroute`、`-sC`、`--script`、`-oA`を使い分ける。
3. **動作原理**：`-sS`はポート判定、`-sV`はサービスとの追加通信。OS推定はTCP/IP応答の比較。TracerouteはTTLを利用。
4. **間違えやすい点**：OSやバージョンの検出は確定情報とは限らない。`-A`は全ポート指定ではない。`safe`カテゴリでも完全無害とは限らない。
5. **技術の違い**：`-sV`はサービス実装、`-O`はOS、`-sC`は追加列挙、`--traceroute`は経路、`-oA`は保存を担当する。

# 10. コマンド早見表

| 目的 | コマンド |
|---|---|
| サービス/バージョン検出 | `sudo nmap -sV TARGET_IP` |
| 軽量バージョン検出（強度2） | `sudo nmap -sV --version-light TARGET_IP` |
| 全プローブ（強度9） | `sudo nmap -sV --version-all TARGET_IP` |
| 強度指定 | `sudo nmap -sV --version-intensity 5 TARGET_IP` |
| OS推定 | `sudo nmap -O TARGET_IP` |
| 経路追跡 | `sudo nmap --traceroute TARGET_IP` |
| デフォルトNSE | `sudo nmap -sC TARGET_IP` |
| 個別NSE | `sudo nmap --script http-date TARGET_IP` |
| 複合検出 | `sudo nmap -A TARGET_IP` |
| Normal保存 | `nmap -oN scan.nmap TARGET_IP` |
| Grepable保存 | `nmap -oG scan.gnmap TARGET_IP` |
| XML保存 | `nmap -oX scan.xml TARGET_IP` |
| 3形式保存 | `nmap -oA scan TARGET_IP` |

# 11. 復習チェックリスト

- [ ] `-sS`と`-sV`の役割と通信の違いを説明できる。
- [ ] `--version-light`（2）と`--version-all`（9）の違いを説明できる。
- [ ] ポート番号からのサービス推測と、実際のバナー検出を区別できる。
- [ ] `-O`の大文字OとOSフィンガープリントの限界を理解した。
- [ ] TTLとホップ数、Nmapと通常のTracerouteの探索順序を説明できる。
- [ ] `-sC`と`--script=default`が同等だと説明できる。
- [ ] NSEスクリプトの説明・カテゴリ・危険性を実行前に確認できる。
- [ ] `http-title`、`ssh-hostkey`、`http-date`の出力を読める。
- [ ] `ssh2-enum-algos`の`server_host_key_algorithms`を確認できる。
- [ ] `-oN`、`-oG`、`-oX`、`-oA`を使い分けられる。
- [ ] スキャン結果を対象IPと調査段階が分かる名前で保存できる。
- [ ] `-A`が何を有効化し、何を意味しないか説明できる。

---

## 参照・注記

- TryHackMe：Nmap Post Port Scans — https://tryhackme.com/room/nmap04
- Nmap公式ドキュメント — https://nmap.org/book/man.html
- Nmap OS Detection — https://nmap.org/book/osdetect.html
- 本ノートは、このチャットで提示された教材本文・出力例をもとに再構成した学習資料。実行結果の一部は要点を抜粋しており、教材中の `10.49.185.96` と `10.201.118.127` は異なる例として混在している。実習では実際に割り当てられたIPを使う。
