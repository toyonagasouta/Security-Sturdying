# Active Reconnaissance（アクティブ偵察）学習ノート

> TryHackMe Active Reconnaissance の日本語学習ノート。原文の重要事項、コマンド、実行例、OSCP向け注意点を整理したもの。対象への調査は明示的な許可の範囲で実施すること。

## 目次
1. [アクティブ偵察の概要](#1-アクティブ偵察の概要)
2. [Webブラウザと開発者ツール](#2-webブラウザと開発者ツール)
3. [pingとICMP](#3-pingとicmp)
4. [tracerouteとmtr](#4-tracerouteとmtr)
5. [Telnetとバナー取得](#5-telnetとバナー取得)
6. [Netcat](#6-netcat)
7. [コマンド早見表](#7-コマンド早見表)
8. [技術の比較](#8-技術の比較)
9. [OSCP学習で重要なポイント](#9-oscp学習で重要なポイント)
10. [復習チェックリスト](#10-復習チェックリスト)

## 1. アクティブ偵察の概要

アクティブ偵察（Active Reconnaissance）は対象のシステムやネットワークと直接通信して情報を集めること。パッシブ偵察（Passive Reconnaissance）は、DNS、WHOIS、証明書ログ、Shodanなどの公開情報を調べ、対象へ直接パケットを送らない。アクティブ偵察では接続、パケット送信、サービス調査を行うため、アクセスログ、IDS、WAF、ハニーポットなどに痕跡が残る。

| 観点 | パッシブ偵察 | アクティブ偵察 |
|---|---|---|
| 対象への直接通信 | なし | あり |
| 主な手段 | DNS、WHOIS、証明書ログ、Shodan | ブラウザ、ping、traceroute、telnet、nc |
| 得られる情報 | 公開情報 | 稼働サービス、ポート、バナー、経路 |
| 検知 | 対象への直接通信は生じない | ログや監視に検知され得る |

前提知識はTCP、UDP、ICMP、ポート番号。現代のネットワークではCDN、WAF、ゼロトラスト、SIEM、EDR、クラウド監視が偵察を検知・制限する。IPv6への対応、HTTPSの普及にも注意する。攻撃側には通常の閲覧に近い通信という観点があり、防御側にはアクセスログやIDS/WAFイベントを確認する観点がある。**許可のないアクティブ偵察は行わない。**

TryHackMeの非加入者向けブラウザ内AttackBoxにはインターネット接続の制限がある場合があり、教材ではOpenVPN接続を案内している。

## 2. Webブラウザと開発者ツール

ブラウザは通常のWebアクセスに見えるため、偵察と一般の閲覧を区別しにくい。ただし、大量アクセス、変更されたヘッダー、異常なUser-Agentなどは検知され得る。

### 通信の基礎
- HTTP：通常 TCP/80。HTTPSへリダイレクトされることが多い。
- HTTPS：通常 TCP/443。
- HTTP/3：QUICを使用し、通常 UDP/443。Networkタブのプロトコル列で `h3` と表示されることがある。
- 標準以外のポートもURLに明記できる：`https://target.com:8443/`、`http://192.168.1.100:8080/`。

### Developer Tools
- Windows / Linux：`Ctrl + Shift + I`
- macOS：`Option + Command + I`

| タブ | 確認するもの |
|---|---|
| Network | リクエスト・レスポンス、`Server`、`X-Powered-By`、`Content-Security-Policy`、Cookie、ステータス、時間 |
| Console | JavaScript実行、エラー、DOM |
| Sources | JavaScript、CSS、HTML、APIエンドポイント、ディレクトリ、内部サービス参照、コメント |
| Application / Storage | Cookie、Local Storage、Session Storage、セッショントークン、誤公開APIキーなど |
| Security | 証明書発行者、有効期間、SAN（関連ドメイン・サブドメインの手掛かり） |

### 拡張機能
- **FoxyProxy**：Burp Suite、ZAP、SOCKS5などのプロキシ切替。
- **User-Agent Switcher and Manager**：ブラウザ・OS・端末を模したUser-Agentに変更。変更パターンはWAF/CDNに検知され得る。
- **Wappalyzer**：CMS、Webサーバー、JavaScriptフレームワーク、解析ツール、CDN、データベースなどを識別。
- **BuiltWith Technology Profiler**：技術識別の代替。
- **WhatRuns**：軽量な技術識別ツール。
- **Library Detector**：JavaScriptライブラリ・フレームワークを中心に検出。

## 3. pingとICMP

`ping` はソナーの反響音に由来し、対象に小さなパケットを送り、応答を待つ。ICMP Echo Request（IPv4 Type 8）を送り、許可されていれば Echo Reply（IPv4 Type 0）を受け取る。応答があれば対象への到達可能性を確認できるが、**無応答だけでは停止と断定できない**。

### 基本コマンド
```bash
ping -c 5 MACHINE_IP
ping -c 5 tryhackme.com
ping -4 -c 5 MACHINE_IP
ping -6 -c 5 MACHINE_IPV6
# Windows
ping -n 5 MACHINE_IP
```

Linuxでは送信回数を省略すると通常継続実行され、`Ctrl+C` で終了する。ホスト名なら先にDNS名前解決を行う。`ping6` が利用できる環境もある。

### 応答がある例（教材の実行結果）
```text
user@AttackBox$ ping -c 5 MACHINE_IP
PING MACHINE_IP (MACHINE_IP) 56(84) bytes of data.
64 bytes from MACHINE_IP: icmp_seq=1 ttl=64 time=0.512 ms
64 bytes from MACHINE_IP: icmp_seq=2 ttl=64 time=0.478 ms
64 bytes from MACHINE_IP: icmp_seq=3 ttl=64 time=0.491 ms
64 bytes from MACHINE_IP: icmp_seq=4 ttl=64 time=0.503 ms
64 bytes from MACHINE_IP: icmp_seq=5 ttl=64 time=0.485 ms

--- MACHINE_IP ping statistics ---
5 packets transmitted, 5 received, 0% packet loss, time 4098ms
rtt min/avg/max/mdev = 0.478/0.494/0.512/0.012 ms
```

- `icmp_seq`：要求の番号。`ttl`：受信したIPパケットの残りTTL。`time`：往復時間（RTT）。
- `5 transmitted, 5 received`：5回すべて応答。`0% packet loss`：この測定で損失なし。
- `rtt min/avg/max/mdev`：往復時間の最小・平均・最大・ばらつき（mdev）。約0.5msという短いRTTは近いネットワークを示唆するが、場所を確定しない。

### TTLとOS推測
TTL（Time To Live）はIPv4では実質的にホップ上限で、ルーターを通るたびに1減る。初期TTLはLinuxで64、Windowsで128が一般的。受信TTLが58なら、初期64の送信元から6ホップを通った可能性がある。ただし初期値・経路が確定しないためOS断定には使えない。

### 応答がない例（教材の実行結果）
```text
user@AttackBox$ ping -c 5 MACHINE_IP
PING MACHINE_IP (MACHINE_IP) 56(84) bytes of data.
From ATTACKBOX_IP icmp_seq=1 Destination Host Unreachable
From ATTACKBOX_IP icmp_seq=2 Destination Host Unreachable
From ATTACKBOX_IP icmp_seq=3 Destination Host Unreachable
From ATTACKBOX_IP icmp_seq=4 Destination Host Unreachable
From ATTACKBOX_IP icmp_seq=5 Destination Host Unreachable

--- MACHINE_IP ping statistics ---
5 packets transmitted, 0 received, +5 errors, 100% packet loss, time 4098ms
```

考えられる原因：VMの停止・起動中・クラッシュ、経路なし、ICMPのファイアウォール制限、NAT、Windows Firewall、クラウド側のフィルタ、自分側の送信制限。`Destination Host Unreachable` は到達できないことを示す。エラーなしの100%損失はICMPフィルタなどの可能性がある。高遅延・損失は混雑、距離、フィルタリングの可能性があり `traceroute` で調べる。

## 4. tracerouteとmtr

`traceroute` は送信元から宛先までのホップを調べ、ルーターのIPや遅延、フィルタリングの手掛かりを得る。BGP、OSPFなどの動的ルーティング、負荷分散、エニーキャストにより、実行ごとに経路が変わることがある。

### 原理
TTL=1、2、3…と増やしたパケットを送る。TTLが0になったルーターはパケットを破棄し、ICMP Time Exceededを返す。これを順番に収集する。初期TTL64のパケットが4ルーターを通れば、到着時のTTLは60。応答しないホップは `*` と表示される場合がある（レート制限、ICMP抑制、フィルタなど）。Linuxの `traceroute` は通常UDPを使い、`-T` でTCP、`-I` でICMPに切り替えられる。

```bash
traceroute 10.48.189.152
traceroute -T 10.48.189.152
traceroute -I 10.48.189.152
traceroute -6 MACHINE_IPV6
traceroute6 MACHINE_IPV6
mtr 10.48.189.152
# Windows
tracert 10.48.189.152
```

`mtr`（My Traceroute）は経路ごとの遅延と損失を継続的に観察する。

### 教材実行例：Traceroute A
```text
AttackBox Terminal - Traceroute A
user@AttackBox$ traceroute tryhackme.com
traceroute to tryhackme.com (172.67.69.208), 30 hops max, 60 byte packets
 1 ec2-3-248-240-5.eu-west-1.compute.amazonaws.com (3.248.240.5) 2.663 ms * ec2-3-248-240-13.eu-west-1.compute.amazonaws.com (3.248.240.13) 7.468 ms
 2 100.66.8.86 (100.66.8.86) 43.231 ms 100.65.21.64 (100.65.21.64) 18.886 ms 100.65.22.160 (100.65.22.160) 14.556 ms
 3 * 100.66.16.176 (100.66.16.176) 8.006 ms *
 4 100.66.11.34 (100.66.11.34) 17.401 ms 100.66.10.14 (100.66.10.14) 23.614 ms 100.66.19.236 (100.66.19.236) 17.524 ms
 5 100.66.7.35 (100.66.7.35) 12.808 ms 100.66.6.109 (100.66.6.109) 14.791 ms *
 6 100.65.14.131 (100.65.14.131) 1.026 ms 100.66.5.189 (100.66.5.189) 19.246 ms 100.66.5.243 (100.66.5.243) 19.805 ms
 7 100.65.13.143 (100.65.13.143) 14.254 ms 100.95.18.131 (100.95.18.131) 0.944 ms 100.95.18.129 (100.95.18.129) 0.778 ms
 8 100.95.2.143 (100.95.2.143) 0.680 ms 100.100.4.46 (100.100.4.46) 1.392 ms 100.95.18.143 (100.95.18.143) 0.878 ms
 9 100.100.20.76 (100.100.20.76) 7.819 ms 100.92.11.36 (100.92.11.36) 18.669 ms 100.100.20.26 (100.100.20.26) 0.842 ms
10 100.92.11.112 (100.92.11.112) 17.852 ms * 100.92.11.158 (100.92.11.158) 16.687 ms
11 100.92.211.82 (100.92.211.82) 19.713 ms 100.92.0.126 (100.92.0.126) 18.603 ms 52.93.112.182 (52.93.112.182) 17.738 ms
12 99.83.69.207 (99.83.69.207) 17.603 ms 15.827 ms 17.351 ms
13 100.92.9.83 (100.92.9.83) 17.894 ms 100.92.79.136 (100.92.79.136) 21.250 ms 100.92.9.118 (100.92.9.118) 18.166 ms
14 172.67.69.208 (172.67.69.208) 17.976 ms 16.945 ms 100.92.9.3 (100.92.9.3) 17.709 ms
```

14行は14ホップを表す。各TTLで3回試すため、同じホップ番号に複数のIPやRTTが並ぶことがある。12行目の `99.83.69.207` は3回とも応答（17.603、15.827、17.351ms）。3行目は1回のみ応答し2つの `*` がある。14行目には宛先 `172.67.69.208` が含まれ、宛先まで到達したと判断できる。ただし同じ行の別の応答が別IPになることもある。

### 教材実行例：Traceroute B
```text
AttackBox Terminal - Traceroute B
user@AttackBox$ traceroute tryhackme.com
traceroute to tryhackme.com (104.26.11.229), 30 hops max, 60 byte packets
 1 ec2-79-125-1-9.eu-west-1.compute.amazonaws.com (79.125.1.9) 1.475 ms * ec2-3-248-240-31.eu-west-1.compute.amazonaws.com (3.248.240.31) 9.456 ms
 2 100.65.20.160 (100.65.20.160) 16.575 ms 100.66.8.226 (100.66.8.226) 23.241 ms 100.65.23.192 (100.65.23.192) 22.267 ms
 3 100.66.16.50 (100.66.16.50) 2.777 ms 100.66.11.34 (100.66.11.34) 22.288 ms 100.66.16.28 (100.66.16.28) 4.421 ms
 4 100.66.6.47 (100.66.6.47) 17.264 ms 100.66.7.161 (100.66.7.161) 39.562 ms 100.66.10.198 (100.66.10.198) 15.958 ms
 5 100.66.5.123 (100.66.5.123) 20.099 ms 100.66.7.239 (100.66.7.239) 19.253 ms 100.66.5.59 (100.66.5.59) 15.397 ms
 6 * 100.66.5.223 (100.66.5.223) 16.172 ms 100.65.15.135 (100.65.15.135) 0.424 ms
 7 100.65.12.135 (100.65.12.135) 0.390 ms 100.65.12.15 (100.65.12.15) 1.045 ms 100.65.14.15 (100.65.14.15) 1.036 ms
 8 100.100.4.16 (100.100.4.16) 0.482 ms 100.100.20.122 (100.100.20.122) 0.795 ms 100.95.2.143 (100.95.2.143) 0.827 ms
 9 100.100.20.86 (100.100.20.86) 0.442 ms 100.100.4.78 (100.100.4.78) 0.347 ms 100.100.20.20 (100.100.20.20) 1.388 ms
10 100.92.212.20 (100.92.212.20) 11.611 ms 100.92.11.54 (100.92.11.54) 12.675 ms 100.92.11.56 (100.92.11.56) 10.835 ms
11 100.92.6.52 (100.92.6.52) 11.427 ms 100.92.6.50 (100.92.6.50) 11.033 ms 100.92.210.50 (100.92.210.50) 10.551 ms
12 100.92.210.139 (100.92.210.139) 10.026 ms 100.92.6.13 (100.92.6.13) 14.586 ms 100.92.210.69 (100.92.210.69) 12.032 ms
13 100.92.79.12 (100.92.79.12) 12.011 ms 100.92.79.68 (100.92.79.68) 11.318 ms 100.92.80.84 (100.92.80.84) 10.496 ms
14 100.92.9.27 (100.92.9.27) 11.354 ms 100.92.80.31 (100.92.80.31) 13.000 ms 52.93.135.125 (52.93.135.125) 11.412 ms
15 150.222.241.85 (150.222.241.85) 9.660 ms 52.93.135.81 (52.93.135.81) 10.941 ms 150.222.241.87 (150.222.241.87) 16.543 ms
16 100.92.228.102 (100.92.228.102) 15.168 ms 100.92.227.41 (100.92.227.41) 10.134 ms 100.92.227.52 (100.92.227.52) 11.756 ms
17 100.92.232.111 (100.92.232.111) 10.589 ms 100.92.231.69 (100.92.231.69) 16.664 ms 100.92.232.37 (100.92.232.37) 13.089 ms
18 100.91.205.140 (100.91.205.140) 11.551 ms 100.91.201.62 (100.91.201.62) 10.246 ms 100.91.201.36 (100.91.201.36) 11.368 ms
19 100.91.205.79 (100.91.205.79) 11.112 ms 100.91.205.83 (100.91.205.83) 11.040 ms 100.91.205.33 (100.91.205.33) 10.114 ms
20 100.91.211.45 (100.91.211.45) 9.486 ms 100.91.211.79 (100.91.211.79) 13.693 ms 100.91.211.47 (100.91.211.47) 13.619 ms
21 100.100.6.81 (100.100.6.81) 11.522 ms 100.100.68.70 (100.100.68.70) 10.181 ms 100.100.6.21 (100.100.6.21) 11.687 ms
22 100.100.65.131 (100.100.65.131) 10.371 ms 100.100.92.6 (100.100.92.6) 10.939 ms 100.100.65.70 (100.100.65.70) 23.703 ms
23 100.100.2.74 (100.100.2.74) 15.317 ms 100.100.66.17 (100.100.66.17) 11.492 ms 100.100.88.67 (100.100.88.67) 35.312 ms
24 100.100.16.16 (100.100.16.16) 19.155 ms 100.100.16.28 (100.100.16.28) 19.147 ms 100.100.2.68 (100.100.2.68) 13.718 ms
25 99.83.89.19 (99.83.89.19) 28.929 ms * 21.790 ms
26 104.26.11.229 (104.26.11.229) 11.070 ms 11.058 ms 11.982 ms
```

Bでは宛先が `104.26.11.229` に解決され、26ホップで到達。AとBでは宛先IP、経路、ホップ数が異なる。CDNやエニーキャスト、負荷分散、経路更新などが影響し得る。経路上のパブリックIPは第三者の所有かもしれず、許可範囲外を調査してはいけない。

## 5. Telnetとバナー取得

TELNET（Teletype Network）は1969年に開発されたリモートCLI用プロトコル。標準TCP/23を使い、ユーザー名・パスワードも平文で送る。リモート管理には暗号化されたSSHが推奨される。ただしTelnetクライアントは任意のTCPポートへ接続でき、サービスの初期応答（バナー）から製品・バージョンを確認する学習に使える。

```bash
# Debian / Ubuntu
apt install telnet
# HTTPサーバーへ接続
telnet 10.48.138.150 80
```

接続後、HTTPリクエストを送る（末尾の空行が必要）。
```http
GET / HTTP/1.1
host: telnet

```

### 教材の実行例（実際の演習VMではWebサーバーが異なる）
```text
Terminal
pentester@TryHackMe$ telnet 10.48.138.150 80
Trying 10.48.138.150...
Connected to 10.48.138.150.
Escape character is '^]'.
GET / HTTP/1.1
host: telnet

HTTP/1.1 200 OK
Server: nginx/1.6.2
Date: Tue, 17 Aug 2021 11:13:25 GMT
Content-Type: text/html
Content-Length: 867
Last-Modified: Tue, 17 Aug 2021 11:12:16 GMT
Connection: keep-alive
ETag: "611b9990-363"
Accept-Ranges: bytes
...
```

`Server: nginx/1.6.2` はサーバーがnginx 1.6.2と申告していることを示す。既知の脆弱性をCVEやExploit-DBで照合する手掛かりとなるが、バナーは偽装可能で、バージョンだけで脆弱性は確定しない。FTP（TCP/21）は接続直後にバナーを送ることが多く、SMTPやPOP3では各プロトコルに沿ってやりとりする。

`Connection closed by foreign host` や `Connection refused` が出る場合は、教材ではVMの起動状態やIPアドレスの再確認を案内している。接続後に待ちすぎるとタイムアウトする場合がある。

TLSで保護されたHTTPS（443）やSMTPS（465）は通常のTelnetでは処理できない。代わりに：
```bash
curl --head https://10.48.138.150
openssl s_client -connect 10.48.138.150:443
# TLS対応のncatも選択肢
ncat --ssl
```

## 6. Netcat

Netcat（`nc`）はTCP/UDP対応の汎用通信ツール。クライアントとして接続、サーバーとして待ち受け、バナー取得、ポート調査、簡単なデータ転送や双方向のテキスト通信に利用できる。NmapのNcatはIPv6やSSLにも対応する。

### TryHackMeのVMに関する注意
Task 3〜5はTask 3のVMを使用するが、Netcatタスクは別VMでFTP（21）が動く。古いVMを停止し、当該タスクの「Start Machine」で新VMを起動し、約2分後に**新しいIPアドレス**を使う。`nc MACHINE_IP 21` が無応答または拒否なら、古いIPを指定していないか確認する。

### バナー取得
```bash
nc MACHINE_IP 80
# 接続後に入力
# GET / HTTP/1.1
# host: netcat
# 空行を送る
nc -v MACHINE_IP 80
nc MACHINE_IP 21
nc MACHINE_IP 25
```

HTTPでは `GET` 行、`host` 行のあと空行が必要。教材では環境によってGET行の後にShift+Enterが必要な場合があると案内する。すぐ切断されるならHTTPでないサービスの可能性もある。FTP（21）やSMTP（25）は接続直後にバナーを送ることが多い。

### 教材のHTTP実行例
```text
Terminal
pentester@TryHackMe$ nc MACHINE_IP 80
GET / HTTP/1.1
host: netcat

HTTP/1.1 200 OK
Server: nginx/1.6.2
Date: Tue, 17 Aug 2021 11:39:49 GMT
Content-Type: text/html
Content-Length: 867
Last-Modified: Tue, 17 Aug 2021 11:12:16 GMT
Connection: keep-alive
ETag: "611b9990-363"
Accept-Ranges: bytes
...
```

`HTTP/1.1 200 OK` はHTTPリクエスト成功、`Server: nginx/1.6.2` はソフトウェアとバージョンの手掛かり、`Content-Type` は本文形式、`Content-Length` は本文の長さ。

### 待ち受けとクライアント通信
```bash
# サーバー側
nc -vnlp 1234
# クライアント側
nc MACHINE_IP 1234
# IPv6で待ち受け
nc -6 -lp 1234
```

接続後は片方で入力した文字がもう片方へ届く。1024未満のポートで待ち受けるには通常root権限などが必要。機密情報の転送には暗号化（`ncat --ssl`、stunnel等）を使用する。

| オプション | 意味 |
|---|---|
| `-l` | 待ち受け |
| `-p` | ポート番号指定 |
| `-n` | 数値のみ、DNS名前解決を行わない |
| `-v` | 詳細表示 |
| `-vv` | より詳細な表示 |
| `-k` | クライアント切断後も待ち受け継続 |
| `-6` | IPv6 |

**注意**：`nc` には複数の実装があり、`-p` の使い方やオプションの対応は異なる。利用環境で `nc -h` を確認する。

## 7. コマンド早見表

| 用途 | コマンド |
|---|---|
| Linux/macOSで10回ping | `ping -c 10 10.48.133.199` |
| Windowsで10回ping | `ping -n 10 10.48.133.199` |
| IPv6 ping | `ping -6 MACHINE_IPV6` / `ping6 MACHINE_IPV6` |
| Linux/macOS経路調査 | `traceroute 10.48.133.199` |
| Windows経路調査 | `tracert 10.48.133.199` |
| IPv6経路調査 | `traceroute -6 MACHINE_IPV6` / `traceroute6 MACHINE_IPV6` |
| 継続経路監視 | `mtr 10.48.133.199` |
| TCP経路調査 | `traceroute -T 10.48.189.152` |
| ICMP経路調査 | `traceroute -I 10.48.189.152` |
| Telnet接続 | `telnet 10.48.133.199 PORT_NUMBER` |
| Netcatクライアント | `nc 10.48.133.199 PORT_NUMBER` |
| Netcatサーバー | `nc -lvnp PORT_NUMBER` |
| Netcat IPv6接続 | `nc -6 MACHINE_IPV6 PORT_NUMBER` |
| HTTPヘッダー | `curl -I http://10.48.133.199` |
| HTTPSヘッダー | `curl -I https://10.48.133.199` |
| TLS接続 | `openssl s_client -connect 10.48.138.150:443` |

`curl -I 10.48.133.199` のようにスキーム省略も可能な場合があるが、HTTPかHTTPSかを明示した方が分かりやすい。

## 8. 技術の比較

| ツール | 主な対象 | 分かること | 注意点 |
|---|---|---|---|
| ブラウザ + DevTools | Web | ヘッダー、JS、証明書、保存データ | 正規の閲覧でもログが残る |
| ping | ICMP | 到達可能性、RTT、TTL | 無応答でもホスト稼働の可能性 |
| traceroute | UDP/TCP/ICMP | ホップ、経路、遅延 | 経路は変化し、`*` は停止を意味しない |
| mtr | 経路測定 | ホップごとの継続的な損失・遅延 | ICMP応答の制限に注意 |
| telnet | TCP | 平文サービスのバナー | 認証情報を含め暗号化しない |
| nc | TCP/UDP | 接続確認、バナー、待ち受け | 実装差、暗号化なしが基本 |
| curl | HTTP/HTTPS | レスポンスヘッダー等 | TLS検証エラーの意味に注意 |

## 9. OSCP学習で重要なポイント

1. **順序立てた情報収集**：許可された対象に対し、ブラウザでWeb情報、`ping` でICMP応答、`traceroute` で経路、`nc` で個別ポート・サービスを確認する。次の段階でNmapによる自動的なホスト探索・ポートスキャンを学ぶ。
2. **ICMPの限界**：応答しないことはホスト停止の証明ではない。TCP/UDPによる確認も検討する。
3. **TTLの理解**：TTLは各ルーターで減少し、`traceroute` はその仕組みとICMP Time Exceededを利用する。OS推測は確率的な手掛かりに過ぎない。
4. **経路は一定ではない**：ロードバランシング、BGP/OSPF、エニーキャスト、フィルタなどにより結果が変わる。
5. **バナーはヒント**：ソフトウェア名・バージョンはCVE/Exploit-DB照合の出発点であり、確定情報ではない。
6. **プロトコルの違い**：HTTPは通常80/TCP、HTTPSは443/TCP、HTTP/3はQUICで443/UDP、FTPは21/TCP、SMTPは25/TCP、Telnetは23/TCP、SMTPSは465/TCP。
7. **TLSと権限**：TelnetでTLSは扱えない。暗号化されたサービスにはcurl、OpenSSL、Ncatなどを使用する。スコープ外の中継ルーター・第三者IPを調査しない。
8. **次の教材**：Nmap、Walking An Application、ステルススキャン、Burp Suite。高度なトピックには遅いタイミング、プロキシチェーン、通常通信に紛れるトラフィックが含まれる。

## 10. 復習チェックリスト

- [ ] パッシブ偵察とアクティブ偵察の違いを説明できる。
- [ ] Network、Sources、Application、Security各タブで何を確認するか分かる。
- [ ] HTTP/HTTPS/HTTP3のポートとTCP/UDPの違いを説明できる。
- [ ] ICMP Echo Request（Type 8）とReply（Type 0）を説明できる。
- [ ] `ping` の `icmp_seq`、`ttl`、`time`、packet loss、RTTを読める。
- [ ] ping無応答でもホスト停止とは断定しない。
- [ ] TTLを1から増やして経路を調べる原理を説明できる。
- [ ] `traceroute` の `*`、複数IP、経路変化を解釈できる。
- [ ] `mtr`、`traceroute -T`、`traceroute -I` の用途が分かる。
- [ ] HTTPリクエスト末尾の空行を理解している。
- [ ] TelnetとSSHの安全性の違いを説明できる。
- [ ] `Server` ヘッダーやFTP/SMTPバナーの意味を理解している。
- [ ] `nc` のクライアント・待ち受けを区別できる。
- [ ] `-l`、`-p`、`-n`、`-v`、`-vv`、`-k`、`-6` の意味が分かる。
- [ ] TryHackMeタスクで正しいVMとIPを使用できる。
- [ ] 調査対象の明示的な許可とスコープを確認する。

---

**教材**：TryHackMe「Active Reconnaissance」からユーザーが提供した英文と、その日本語訳に基づく統合学習ノート。原文の実行結果は教材例として掲載し、実際の環境では異なる可能性がある。
