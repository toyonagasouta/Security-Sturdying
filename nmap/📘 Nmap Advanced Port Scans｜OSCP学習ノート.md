# Nmap Advanced Port Scans | OSCP学習ノート

> TryHackMe「Nmap Advanced Port Scans」の学習内容を、日本語で復習できるように整理したノート。対象は許可された演習環境のみ。
>
> 原文: https://tryhackme.com/room/nmap03

## 目次
1. [前提知識と判定状態](#1-前提知識と判定状態)
2. [高度なTCPポートスキャン](#2-高度なtcpポートスキャン)
3. [ACK・Window・カスタムスキャン](#3-ackwindowカスタムスキャン)
4. [送信元偽装とデコイ](#4-送信元偽装とデコイ)
5. [ファイアウォール・IDS・断片化](#5-ファイアウォールids断片化)
6. [Idle / Zombieスキャン](#6-idle--zombieスキャン)
7. [結果表示とデバッグ](#7-結果表示とデバッグ)
8. [実習の準備と注意点](#8-実習の準備と注意点)
9. [コマンド早見表](#9-コマンド早見表)
10. [OSCP向け重要ポイントと復習チェック](#10-oscp向け重要ポイントと復習チェック)

## 1. 前提知識と判定状態

TCPの代表的な6フラグは `SYN`、`ACK`、`FIN`、`RST`、`PSH`、`URG`。各フラグは1ビット（0または1）。通常の接続開始ではSYNが設定され、3ウェイハンドシェイクで接続が確立される。

| 状態 | 意味 |
|---|---|
| `open` | ポートでサービスが待ち受けている |
| `closed` | ポートに到達できるが待ち受けサービスがない |
| `filtered` | フィルタリング等のため開閉を判断できない |
| `unfiltered` | 到達できるが開閉は判断できない（ACKスキャン等） |
| `open\|filtered` | 開いているかフィルタリングされているか区別できない |

**最重要:** `unfiltered` は `open` ではない。`open|filtered` も開放を断定しない。

## 2. 高度なTCPポートスキャン

### フラグ組み合わせ

| スキャン | オプション | SYN | ACK | FIN | RST | PSH | URG | 設定ビット数 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| Null | `-sN` | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| FIN | `-sF` | 0 | 0 | 1 | 0 | 0 | 0 | 1 |
| Xmas | `-sX` | 0 | 0 | 1 | 0 | 1 | 1 | 3 |
| Maimon | `-sM` | 0 | 1 | 1 | 0 | 0 | 0 | 2 |
| ACK | `-sA` | 0 | 1 | 0 | 0 | 0 | 0 | 1 |
| Window | `-sW` | 0 | 1 | 0 | 0 | 0 | 0 | 1 |

### Null Scan（`-sN`）

フラグをすべて0にしたTCPパケットを送る。典型的なRFC準拠の挙動では、閉じたポートはRSTを返し、開いたポートは応答しない。無応答はファイアウォールによる破棄の可能性もあるため `open|filtered`。

```bash
sudo nmap -sN MACHINE_IP
```

### FIN Scan（`-sF`）

FINのみを設定。閉じたポートはRST、開いたポートは無応答が期待される。無応答は `open|filtered`。

```bash
sudo nmap -sF MACHINE_IP
```

### Xmas Scan（`-sX`）

FIN・PSH・URGを同時に設定する。クリスマスツリーのライトになぞらえた名称。RSTなら `closed`、無応答なら `open|filtered`。

```bash
sudo nmap -sX MACHINE_IP
```

**共通の注意:** TCP実装によって挙動が異なる。単純なステートレスフィルターには特徴が出る場合があるが、ステートフルファイアウォールやOS実装により期待通りにならない。

### Maimon Scan（`-sM`）

1996年にUriel Maimonが説明した方式。FINとACKを設定。一部の古いBSD系実装では、開いたポートが応答しない一方、閉じたポートはRSTを返す。多くの現代的な対象は開閉にかかわらずRSTを返し、開いたポートを検出できないことがある。

```bash
sudo nmap -sM MACHINE_IP
```

**演習の例:** Linux対象で1000ポートすべて `closed` と表示されても、本当にすべて閉じていると断定しない。

## 3. ACK・Window・カスタムスキャン

### ACK Scan（`-sA`）

ACKのみを設定した、既存接続に属さないパケットを送信する。RST応答があれば `unfiltered`、応答がなければ `filtered` と判断することがある。**サービスの稼働ではなく、ファイアウォールの通過可否を調べる。**

```bash
sudo nmap -sA MACHINE_IP
```

原文の実習例：ファイアウォール無効時は1000ポートすべて `unfiltered`。有効時は995ポートが `filtered`、22/25/80/443/5000が `unfiltered`。この5ポートにサービスがあるとは限らない。

### Window Scan（`-sW`）

ACKスキャンに似ているが、RST応答の **TCP Windowフィールド** を利用する。特定のTCP実装では開閉を区別できるが、すべてのシステムで機能するわけではない。

```bash
sudo nmap -sW MACHINE_IP
```

原文のLinux実習では、ファイアウォール無効時に1000ポートすべて `closed` と表示。ファイアウォール有効時には22/25/80/443/5000が `closed`、残り995が `filtered`。この `closed` はWindow方式の実装依存の判定であり、実際のサービス状態を保証しない。

### Custom Scan（`--scanflags`）

TCPフラグを任意に組み合わせる。結果を解釈するには、対象OSやフィルターの挙動を理解する必要がある。

```bash
sudo nmap --scanflags RSTSYNFIN MACHINE_IP
sudo nmap --scanflags URGACKPSHRSTSYNFIN MACHINE_IP
```

## 4. 送信元偽装とデコイ

### IP Spoofing（`-S`）

送信元IPを偽装すると、応答は原則として偽装IP宛てに返る。**応答を観測できるネットワーク位置にいなければ、結果を取得できない。**

```bash
sudo nmap -e NET_INTERFACE -Pn -S SPOOFED_IP MACHINE_IP
```

- `-S`: 送信元IPアドレスを指定
- `-e`: 使用するネットワークインターフェースを指定
- `-Pn`: ホスト発見プローブを省略して対象を稼働中として扱う

### MAC Spoofing（`--spoof-mac`）

同一のEthernet / Wi-Fiリンク上で、送信元MACアドレスを指定する。

```bash
sudo nmap --spoof-mac SPOOFED_MAC MACHINE_IP
```

### Decoy Scan（`-D`）

複数のIPアドレスからスキャンが来ているように見せる。`ME` は自分のIP、`RND` はランダムなデコイを意味する。デコイ宛ての返信は通常、自分には届かない。

```bash
sudo nmap -D 10.10.0.1,10.10.0.2,ME MACHINE_IP
sudo nmap -D 10.10.0.1,10.10.0.2,RND,RND,ME MACHINE_IP
```

TryHackMeの演習ではWiresharkで送信元を観察する。

```bash
sudo nmap -sS -p 80 -D RND,RND,ME MACHINE_IP
```

Wireshark表示フィルター例：`ip.dst == MACHINE_IP`（実際のIPに置換）。

## 5. ファイアウォール・IDS・断片化

### Firewall と IDS

- **Firewall:** ルールに基づきパケットを許可・遮断。原則拒否＋例外許可、または原則許可＋例外拒否など。
- **IDS:** パケットの特徴や通信パターンを検査し、検知ルールに合致すれば警告。基本的に「検知」と「遮断」は別の役割。
- 単純な検査装置では断片化により見え方が変わる場合があるが、回避が保証されるわけではない。

### IP Fragmentation

| オプション | 意味 |
|---|---|
| `-f` | IPデータ部分を8バイト単位に断片化 |
| `-ff` | 16バイト単位に断片化 |
| `--mtu NUM` | フラグメントのデータサイズを指定（8の倍数） |
| `--data-length NUM` | 追加のランダムデータを指定バイト数だけ付加 |
| `--source-port PORT_NUM` | 送信元ポート番号を指定 |

原文の例：TCPヘッダー最小20バイト＋MSSオプション4バイト＝24バイト。`-f` では8＋8＋8の3フラグメント、`-ff` では16＋8の2フラグメント。各フラグメントにIPヘッダーが付く。IPの **Identification（ID）** と **Fragment Offset** が受信側の再構成に役立つ。

```bash
wireshark
sudo nmap -sS -p80 -f MACHINE_IP
```

原文のWireshark例では3つのフレームに分かれ、再構成されたSYNが確認できる。

## 6. Idle / Zombieスキャン

**狙い:** 送信元をアイドルホスト（ゾンビ）に偽装し、そのホストのIP ID変化から対象ポートの状態を間接的に推測する。

```bash
sudo nmap -sI ZOMBIE_IP MACHINE_IP
```

原文の3段階：

1. アイドルホストにSYN/ACKを送り、RST応答のIP IDを記録する。
2. アイドルホストのIPに偽装したSYNを対象ポートへ送る。
3. アイドルホストに再度SYN/ACKを送り、RST応答のIP IDを比較する。

| 対象ポート | 対象からゾンビへの応答 | ゾンビの追加応答 | 原文の想定IP ID差 |
|---|---|---|---|
| Open | SYN/ACK | RST | 2 |
| Closed | RST | なし | 1 |
| Filtered | 応答なし | なし | 1 |

**成立条件:** ゾンビホストが静かで、IP IDが予測可能に増加すること。ほかの通信やOSのIP ID生成方式によって結果が不正確になる。上表は原文の単純化されたモデル。

## 7. 結果表示とデバッグ

| オプション | 役割 |
|---|---|
| `--reason` | 判定理由（ARP応答、SYN/ACK、RSTなど）を表示 |
| `-v` | 詳細表示 |
| `-vv` | より詳細な表示。進捗や発見ポート、送受信統計など |
| `-d` | デバッグ情報 |
| `-dd` | さらに詳細なデバッグ情報 |

```bash
sudo nmap -sS MACHINE_IP
sudo nmap -sS --reason MACHINE_IP
sudo nmap -sS -vv MACHINE_IP
```

`--reason` 出力の読み方：

- `received arp-response`: ARP応答がありホストを稼働中と判断。
- `syn-ack`: SYN/ACK受信を根拠にポートを `open` と判断。
- `Reason: 994 resets`: 994個のRST応答が閉鎖判定の根拠。
- `ttl 64`: 受信パケットのTTL値。

## 8. 実習の準備と注意点

1. TryHackMeでAttackBoxとLab Machineを起動する。VPNを利用する場合はその環境に合わせる。
2. `MACHINE_IP` をその時点で割り当てられたラボIPに置換する。教材中のIPは例示であり、固定とは限らない。
3. サービス準備確認：

```bash
sudo nmap -Pn -p 22,80,5000 MACHINE_IP
```

4. Task 2・3ではファイアウォールを無効にする。`http://MACHINE_IP:5000` の管理ページで、表示と実際の状態がずれる場合は **Activate → Deactivate** を行う。
5. ACK / Windowのファイアウォール比較実習では、ページで **Activate** して有効化を確認する。終了後は **Deactivate**。必要なら再度 **Activate → Deactivate**。
6. Nmapの一部スキャンにはroot権限が必要なので、例では `sudo` を使用する。
7. `sudo: unable to resolve host` やDNSの警告は、スキャン結果のポート判定とは別の環境上の警告である場合がある。

## 9. コマンド早見表

| 用途 | 例 |
|---|---|
| Null | `sudo nmap -sN MACHINE_IP` |
| FIN | `sudo nmap -sF MACHINE_IP` |
| Xmas | `sudo nmap -sX MACHINE_IP` |
| Maimon | `sudo nmap -sM MACHINE_IP` |
| ACK | `sudo nmap -sA MACHINE_IP` |
| Window | `sudo nmap -sW MACHINE_IP` |
| Custom | `sudo nmap --scanflags RSTSYNFIN MACHINE_IP` |
| IP spoof | `sudo nmap -e NET_INTERFACE -Pn -S SPOOFED_IP MACHINE_IP` |
| MAC spoof | `sudo nmap --spoof-mac SPOOFED_MAC MACHINE_IP` |
| Decoy | `sudo nmap -D DECOY_IP,ME MACHINE_IP` |
| Idle | `sudo nmap -sI ZOMBIE_IP MACHINE_IP` |
| Fragment | `sudo nmap -sS -p80 -f MACHINE_IP` |
| 理由表示 | `sudo nmap -sS --reason MACHINE_IP` |
| 詳細表示 | `sudo nmap -sS -vv MACHINE_IP` |

## 10. OSCP向け重要ポイントと復習チェック

### 判断の目安

- **Null / FIN / Xmas:** SYNだけをブロックする単純なステートレスフィルターが疑われる場合。ただし無応答＝開放ではない。
- **Maimon:** 一部の古いBSD系実装でのみ特徴が出る。現代の一般的な環境では優先度が低い。
- **ACK / Window:** ファイアウォールがどのポートを通すかを調べたい場合。サービス列は開放の証明ではない。
- **Decoy / Fragmentation:** 送信元の見え方やパケットの見え方を変える技術。検知回避を保証しない。
- **Idle:** 静かで適切なIP ID挙動を持つゾンビホストが必要。
- **`--reason`:** 想定外の結果の判定根拠を確認する。

### 自己確認チェックリスト

- [ ] TCPの6フラグと3ウェイハンドシェイクを説明できる。
- [ ] Null / FIN / Xmas / Maimonの設定フラグ数を即答できる。
- [ ] RSTと無応答から `closed` と `open|filtered` を区別できる。
- [ ] `unfiltered` と `open` が異なる理由を説明できる。
- [ ] ACKとWindowの違いをTCP Windowフィールドを使って説明できる。
- [ ] 偽装IPへの返信が自分に届かない理由を説明できる。
- [ ] `ME` と `RND` の意味を説明できる。
- [ ] `-f` と `-ff` のフラグメントサイズを覚えている。
- [ ] Idle ScanでIP ID差が1/2となる原理を説明できる。
- [ ] `--reason`、`-vv`、`-dd` の使い分けができる。

### 一言でまとめると

> **スキャン結果は、送ったフラグだけでなく、対象OSのTCP実装・ファイアウォール・ネットワーク経路・受信した応答によって決まる。**

---

**出典:** ユーザー提供のTryHackMe「Nmap Advanced Port Scans」教材テキストおよび本会話の日本語解説をもとに再構成。これは学習用要約であり、教材本文の逐語的な全文転載ではない。
