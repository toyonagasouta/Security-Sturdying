# Passive Reconnaissance（パッシブ偵察）学習ノート

> TryHackMe Network Security Module / OSCP学習向け日本語翻訳・解説  
> 対象：ルームの導入、偵察の分類、WHOIS/RDAP、DNS、サブドメイン探索、Shodan、まとめ。  
> **除外**：個別の演習設問の翻訳・解答、およびShodanログインエラーに関するやり取り。教材に含まれる操作例と学習用コマンドは掲載する。

## 目次

1. [導入と学習目標](#1-導入と学習目標)
2. [偵察の基本と二つの分類](#2-偵察の基本と二つの分類)
3. [WHOISとRDAP](#3-whoisとrdap)
4. [DNSレコードの調査：nslookupとdig](#4-dnsレコードの調査nslookupとdig)
5. [パッシブなサブドメイン探索](#5-パッシブなサブドメイン探索)
6. [Shodanによる公開サービスの調査](#6-shodanによる公開サービスの調査)
7. [OSCP学習で重要なポイント](#7-oscp学習で重要なポイント)
8. [今回の学習内容の整理](#8-今回の学習内容の整理)
9. [復習チェックリスト](#9-復習チェックリスト)

---

# 1. 導入と学習目標

## 概要

TryHackMeの **Passive Reconnaissance（パッシブ偵察）** はNetwork Security Moduleの出発点である。パッシブ偵察とは、**対象と直接やり取りせず、公開情報源から情報を収集すること**。対象と直接通信して検知される可能性があるアクティブ偵察と対照的である。ペネトレーションテスト、バグバウンティ、スレットハンティングの初期段階で有用であり、GDPRやCCPAなどのプライバシー法があっても、DNS、WHOIS、証明書ログ、検索エンジン、デバイス調査サービスには公開情報が残る。

## 学習目標

1. `whois` によるドメイン登録情報の確認。
2. `dig`（互換性のため `nslookup` も）によるDNSレコードの照会。
3. 公開WHOIS・DNSリゾルバを使う照会がパッシブとみなされる理由の理解。
4. DNSDumpsterおよびCertificate Transparency（CT）ログによるサブドメイン発見。
5. Shodan.ioによる公開サービスの情報収集。

## 前提条件と環境

基本的なネットワーク知識とLinuxターミナル操作が必要。復習用教材は [Networking](https://tryhackme.com/module/networking) と [Linux Fundamentals](https://tryhackme.com/module/linux-fundamentals)。このルームは対象マシンのデプロイ不要で、主に公開インターネット上のTryHackMe関連データを使う。

教材の注意では、無料利用のブラウザ内AttackBoxには直接インターネットアクセスがないため、DNSDumpster、Shodan、crt.sh等のWeb参照が必要ならTask 1のOpenVPN接続を利用するよう案内している。

---

# 2. 偵察の基本と二つの分類

## 概要

孫子の『孫子の兵法』の「敵を知り、己を知れば、勝利が揺らぐことはない」という考え方はサイバーセキュリティにも当てはまる。攻撃者・倫理的ハッカーは弱点を探すため対象の情報を集め、防御者は公開情報から何が知られるかを把握して露出を減らす。

**Reconnaissance（Recon：偵察）** は対象について情報を集める予備調査であり、Unified Kill ChainやCyber Kill Chainの派生モデルでも初期フェーズに位置する。Unified Kill Chainでは、足がかりを得る前に対象の理解を深める。

## パッシブ偵察（Passive Reconnaissance）

公開情報だけを利用し、対象に直接パケットを送らず、直接接触もしない。離れた場所から双眼鏡で観察するようなもの。

代表例：

1. 公開DNSリゾルバからA、MX、TXT等を照会。
2. `crt.sh` 等のCTログで証明書やサブドメインを検索。
3. LinkedInや企業採用ページから技術スタックを推測。
4. 公開ニュース、プレスリリース、Pasteサイト上の流出文書を読む。
5. ShodanやCensysで公開デバイスを調査。
6. 公開GitHubリポジトリで設定ファイルやハードコードされた認証情報の露出を調べる。

## アクティブ偵察（Active Reconnaissance）

対象と直接やり取りする。送信したプローブは記録、検知、遮断され得る。建物に近づき、ドアの鍵や警報装置を確認することに相当する。

代表例：

1. ICMP PingやARPリクエストで稼働ホストを発見。
2. Nmap、masscanによるポートスキャン・サービス列挙。
3. WebアプリやAPIへのアクセス、エンドポイントのファジング、ディレクトリのブルートフォース探索。
4. フィッシング、ビッシング、口実を使った電話などのソーシャルエンジニアリング。
5. テールゲーティングや業者へのなりすましなどの物理的接近。

IDS/IPS、WAF、ログなどで検知され得るため、許可されたバグバウンティのスコープやペネトレーションテスト契約がない場合は法的問題につながることがある。**ネットワークパケットを送らなくても、対象組織の従業員に直接質問すればアクティブ偵察**である。

| 観点 | パッシブ | アクティブ |
|---|---|---|
| 情報源 | 公開された第三者情報 | 対象との直接的なやり取り |
| 例 | WHOIS、公開CTログ、Shodan検索 | Nmap、Ping、対象への直接質問 |
| 対象による検知 | 比較的されにくい | 検知・記録・遮断され得る |
| 注意点 | 情報が古い可能性 | 明示的な許可とスコープが重要 |

**防御者の視点**：Shodan/Censysのアラート、CTログ監視、自動OSINTツールで、自組織の公開情報の露出を減らす。

---

# 3. WHOISとRDAP

## 概要・仕組み

WHOISは [RFC 3912](https://www.ietf.org/rfc/rfc3912.txt) に定義された問い合わせ・応答プロトコル。従来のWHOISサーバーは **TCPポート43** で待ち受け、ドメイン登録事業者（Registrar）が管理する登録情報を提供する。

非公開化されていなければ、次の情報が取得できる。

| 項目 | 意味 |
|---|---|
| Registrar | NamecheapやGoDaddyなどの登録事業者 |
| Registrant contact | 氏名、組織、住所、電話、メール。プライバシー保護により `Withheld for Privacy` 等に置換されることが多い |
| Creation / Updated / Expiration | 登録日、最終更新日、有効期限 |
| Name servers | 対象ドメインの権威DNSサーバー |
| Status | `clientTransferProhibited` などの移管制限状態 |
| Abuse contacts | 不正利用の報告先メール・電話 |

GDPR（2018年）やCCPA、プライバシー代理登録の普及で個人情報の公開は少なくなった。調査では日付（ドメインの運用年数や更新時期）、レジストラ、ネームサーバー、履歴が重要となる。Whoxyなどの履歴サービスは以前の所有者、レジストラ変更、ネームサーバー移行を示し、過去の侵害やインフラ変更の手がかりになる場合がある。

## WHOISからRDAPへの移行

教材によれば、**2025年1月28日**にICANNはgTLD向けの従来WHOISプロトコルを終了し、**RDAP（Registration Data Access Protocol）** に移行した。RDAPはHTTPS、構造化JSON、国際化、差別化されたアクセス制御、データ保護対応を特徴とする。古いWHOISクライアントも旧サーバー等を介して動作する場合がある。`curl` やOpenRDAP等のクライアントでアクセスできる。

| 項目 | WHOIS | RDAP |
|---|---|---|
| 通信 | 通常TCP/43 | HTTPS |
| 形式 | プレーンテキスト中心 | JSON |
| 暗号化 | 標準ではなし | HTTPS |
| 自動処理 | 出力形式が不統一 | 構造化され解析しやすい |
| アクセス制御 | 限定的 | より細かい制御をサポート |

## 実行コマンド

```bash
# インターネット接続の簡易確認
dig @1.1.1.1 tryhackme.com A +short

# 従来WHOIS
whois tryhackme.com

# RDAPのJSONを整形表示
curl -s https://rdap.verisign.com/com/v1/domain/tryhackme.com | jq .

# 自分のDebian/Ubuntu系環境にjqがない場合
sudo apt install jq
```

- `@1.1.1.1`：問い合わせ先DNSリゾルバ。
- `A`：IPv4アドレスのレコード。
- `+short`：簡潔なDNS回答。
- `curl -s`：進捗表示や通常のエラーメッセージを抑えるsilentオプション。
- `|`：前のコマンドの標準出力を次のコマンドへ渡す。
- `jq .`：JSONを読みやすく整形。

`dig` でIPアドレスが返れば接続確認の目安になる。タイムアウトやネットワーク到達不能なら教材のOpenVPN接続案内を確認する。

## WHOIS実行結果（教材例・原文の抜粋）

```text
[Querying whois.verisign-grs.com]
[Redirected to whois.namecheap.com]
[Querying whois.namecheap.com]
[whois.namecheap.com]
Domain name: tryhackme.com
Registry Domain ID: 2282723194_DOMAIN_COM-VRSN
Registrar WHOIS Server: whois.namecheap.com
Registrar URL: http://www.namecheap.com
Updated Date: 2021-05-01T19:43:23.31Z
Creation Date: 2018-07-05T19:46:15.00Z
Registrar Registration Expiration Date: 2027-07-05T19:46:15.00Z
Registrar: NAMECHEAP INC
Registrar IANA ID: 1068
Registrar Abuse Contact Email: abuse@namecheap.com
Registrar Abuse Contact Phone: +1.6613102107
Reseller: NAMECHEAP INC
Domain Status: clientTransferProhibited https://icann.org/epp#clientTransferProhibited
Registry Registrant ID:
Registrant Name: Withheld for Privacy Purposes
Registrant Organization: Privacy service provided by Withheld for Privacy ehf
[...]
URL of the ICANN WHOIS Data Problem Reporting System: http://wdprs.internic.net/
>>> Last update of WHOIS database: 2021-08-25T14:58:29.57Z <<<
For more information on Whois status codes, please visit https://icann.org/epp
```

**読み方**：VerisignからレジストラのNamecheapへ問い合わせが引き継がれている。`Creation Date` は登録日、`Expiration Date` は期限、`clientTransferProhibited` は移管制限、`Withheld for Privacy Purposes` は登録者名の非公開を示す。`Registrar IANA ID` は登録事業者の識別番号、`Abuse Contact` は不正利用の報告先。

## RDAP実行結果（教材掲載の概略例）

```json
{
  "domain": "tryhackme.com",
  "handle": "2282723194_DOMAIN_COM-VRSN",
  "ldhName": "TRYHACKME.COM",
  "status": ["clientTransferProhibited"],
  "registrar": "NAMECHEAP INC",
  "events": [
    {"eventAction": "registration", "eventDate": "2018-07-05T19:46:15.00Z"},
    {"eventAction": "last update", "eventDate": "2025-05-11T...Z"},
    {"eventAction": "expiration", "eventDate": "2034-07-05T19:46:15.00Z"}
  ],
  "nameservers": ["..." ]
}
```

**注意**：これは教材が示す簡略化した例で、実際のRDAPのJSON構造をそのまま再現したものではない。WHOIS例とRDAP例の期限も異なるため、**現在の登録情報とみなさず、実際の照会結果を確認する**。

### 注目点と代替サービス

- Verisignから登録事業者へのリダイレクト経路。
- 登録・更新・期限の日付。
- 権威ネームサーバー（許可された範囲でのみ追加調査）。
- `clientTransferProhibited` 等のステータス。
- [ICANN WHOIS（従来）](https://whois.icann.org/)、[ICANN Lookup（RDAP中心）](https://lookup.icann.org/)、[Whoxy（履歴、無料利用に制限）](https://www.whoxy.com/)。

---

# 4. DNSレコードの調査：nslookupとdig

## 概要

WHOISから権威ネームサーバーを確認した後はDNSレコードを照会する。公開リゾルバに問い合わせ、対象のサーバーに直接通信しないという意味で教材はパッシブ偵察と位置付けている。DNSレコードからIPアドレス、メールサーバー、SPF/DMARC、認証用TXT文字列などを確認できる。

`nslookup`（Name Server Lookup）は古くから使われ、Windowsや古い資料との互換性に役立つ。`dig`（Domain Information Groperという後付けの展開名でも知られる）はTTLなどを含む整った出力が得られ、複雑な照会やスクリプト処理に向くため推奨される。

## 主要レコード

| 種類 | 役割 |
|---|---|
| A | IPv4アドレス |
| AAAA | IPv6アドレス |
| CNAME | 別の正規ドメイン名への別名 |
| MX | メール配送先サーバーと優先順位 |
| SOA | プライマリ権威ネームサーバー、管理者連絡先、ゾーンのシリアル番号など |
| TXT | 任意のテキスト。SPF、DKIM、DMARC、ドメイン所有確認など |

## nslookupの構文と実行例

```bash
nslookup DOMAIN_NAME
nslookup -type=TYPE DOMAIN_NAME [SERVER]
nslookup -type=A tryhackme.com 1.1.1.1
nslookup -type=MX tryhackme.com
```

- `-type=A`：Aレコードを指定。
- `-type=MX`：MXレコードを指定。
- 末尾の `1.1.1.1`：使用するDNSサーバー。省略時はシステムのデフォルトリゾルバ。

**Aレコード実行結果（教材例）**

```text
Server:         1.1.1.1
Address:        1.1.1.1#53

Non-authoritative answer:
Name: tryhackme.com
Address: 172.67.69.208
Name: tryhackme.com
Address: 104.26.11.229
Name: tryhackme.com
Address: 104.26.10.229
```

`1.1.1.1#53` は問い合わせ先とポート53を示す。`Non-authoritative answer` は権威サーバーから直接得た回答ではなく、リゾルバからの回答であることを示す。例のIPはCloudflareのAnycastに関係する可能性がある。ペネトレーションテストでは、各IPが許可スコープに含まれるかを確認する。

**MXレコード実行結果（教材例）**

```text
Server:         127.0.0.53
Address:        127.0.0.53#53

Non-authoritative answer:
tryhackme.com mail exchanger = 1 aspmx.l.google.com.
tryhackme.com mail exchanger = 5 alt1.aspmx.l.google.com.
tryhackme.com mail exchanger = 5 alt2.aspmx.l.google.com.
tryhackme.com mail exchanger = 10 alt3.aspmx.l.google.com.
tryhackme.com mail exchanger = 10 alt4.aspmx.l.google.com.
....
```

MXレコードでは **数字が小さいほど優先順位が高い**。この例ではGoogle Workspace系のメールサーバーが使われている。`127.0.0.53` はローカルのDNSスタブリゾルバとして使われることがあるアドレス。

## 権威ネームサーバー、キャッシュ、SOA

DNSレコードの正式な回答を保持するのが権威ネームサーバー。`1.1.1.1` のような再帰リゾルバは回答をキャッシュできるため、`Non-authoritative answer` と表示される。SOAレコードのシリアル番号はゾーンの変更管理に利用され、セカンダリDNSサーバーはプライマリのシリアル番号の増加を検知してゾーン転送し、同期を維持する。

## digの構文と実行例

```bash
dig [@SERVER] DOMAIN_NAME [TYPE]
dig @1.1.1.1 tryhackme.com MX
```

**実行結果（教材例）**

```text
; <<>> DiG 9.18.28-0ubuntu0.22.04.1-Ubuntu <<>> @1.1.1.1 tryhackme.com MX
; (1 server found)
;; global options: +cmd
;; Got answer:
;; ->>HEADER<<- opcode: QUERY, status: NOERROR, id: 12345
;; flags: qr rd ra; QUERY: 1, ANSWER: 5, AUTHORITY: 0, ADDITIONAL: 1

;; ANSWER SECTION:
tryhackme.com. 300 IN MX 1 aspmx.l.google.com.
tryhackme.com. 300 IN MX 5 alt1.aspmx.l.google.com.
tryhackme.com. 300 IN MX 5 alt2.aspmx.l.google.com.
tryhackme.com. 300 IN MX 10 alt3.aspmx.l.google.com.
tryhackme.com. 300 IN MX 10 alt4.aspmx.l.google.com.

;; Query time: 28 msec
;; SERVER: 1.1.1.1#53(1.1.1.1) (UDP)
;; WHEN: Mon Jan 26 22:00:00 UTC 2026
;; MSG SIZE rcvd: 152
```

**実行結果の意味**

| 表示 | 意味 |
|---|---|
| `opcode: QUERY` | 通常のDNS問い合わせ |
| `status: NOERROR` | DNS応答の処理状態が正常（対象レコードの存在まで保証するわけではない） |
| `id` | 問い合わせ識別子 |
| `qr` | 応答メッセージ |
| `rd` | 再帰問い合わせ要求 |
| `ra` | 再帰問い合わせ可能 |
| `QUERY: 1 / ANSWER: 5` | 質問1件、回答レコード5件 |
| `300` | TTL（キャッシュの残り有効期間、秒） |
| `IN` | インターネットクラス |
| `MX 1` | MXレコード、優先順位1 |
| `Query time: 28 msec` | 問い合わせ時間 |
| `SERVER ... (UDP)` | 応答したDNSサーバー、ポート、トランスポート |
| `WHEN` | 実行日時 |
| `MSG SIZE rcvd: 152` | 受信メッセージサイズ（バイト） |

**重要**：`300` はTTL、`1` はMX優先順位。両者を混同しない。

### プライバシーと防御者の視点

教材は、ISPによるDNS問い合わせ記録を避ける方法として、DoH/DoTに対応する公開リゾルバ（例：`1.1.1.1`）を紹介している。ただし **`dig @1.1.1.1 ...` だけではDoH/DoTによる暗号化は有効にならない**。暗号化するには対応する設定・クライアントが必要。防御者は新しいMXレコードや不審なTXTレコード等の予期しない変更を監視し、設定ミスや乗っ取りの兆候を確認する。

---

# 5. パッシブなサブドメイン探索

## 概要

通常の `dig` / `nslookup` は既知の名前を解決するもので、`blog.tryhackme.com`、`app.tryhackme.com`、`dev.internal.company.com` などの未知のサブドメインを自動列挙しない。サブドメインには、古いCMS、開発用パネル、シャドーIT、設定ミス、公開API、管理ポータルなどの追加の攻撃対象領域が含まれることがある。

## DNSDumpster

DNSDumpsterは検索エンジンキャッシュ、ゾーン転送に関するデータベース、証明書記録などの公開DNS情報を集約する無料サービス。教材ではブルートフォース列挙を行わないパッシブな手段として説明している。検索結果には次の情報が含まれる。

- サブドメインとホスト。
- 解決済みIPと地理的位置。
- MX、TXT、CNAME等のDNSレコード。
- サブドメイン、IP、メールサーバーの関係を示すグラフ。

`tryhackme.com` を検索すると、通常の既知名への問い合わせでは見つからない `blog.tryhackme.com` のような情報が得られる場合がある。

## Certificate Transparency（CT）ログとcrt.sh

CTは参加認証局が発行したSSL/TLS証明書を公開ログに記録する仕組み。教材では2015年頃から必須になったと説明されているが、適用時期や範囲はブラウザ・認証局のポリシーによって異なる。証明書の **SAN（Subject Alternative Name：サブジェクト代替名）** には対象ドメイン・サブドメインが列挙されるため、ログから対象に通信せず名前を発見できる。

```text
https://crt.sh
検索文字列: %.tryhackme.com
```

`%` は検索のワイルドカード。教材ではDNSDumpster単独より10～100倍多くのサブドメインが見つかることがあるとしているが、結果は対象や時期で異なる。crt.shは無料コミュニティサービスで、混雑時にはHTTP 502/503を返す場合がある。別のフロントエンドとしてCensysの証明書検索も利用できる。

**注意**：証明書に名前が載っていても、そのホストが現在稼働しているとは限らない。また、CTログは発行された証明書を対象とするため、全サブドメインの完全な一覧ではない。

## その他の手段と防御者の視点

- **SecurityTrails**：公開情報検索。無料検索には制限がある。
- **Subfinder**：複数のパッシブ情報源を集約するコマンドラインツール。
- **防御者**：CTログやサブドメイン一覧を監視し、参照先が消失したDangling DNSレコード（サブドメイン乗っ取りのリスク）や未承認サブドメインを検出する。

---

# 6. Shodanによる公開サービスの調査

## 概要・動作原理

**Shodan.io** はインターネット接続デバイス向け検索エンジン。Googleが主にWebページをインデックス化するのに対し、Shodanはサーバー、IoT機器、カメラ、ルーター、産業用制御システムなどを対象に、公開インターネットを継続的にスキャンしてポート・サービス応答・バナーを収集し検索可能にする。

**重要な区別**：Shodan運営側のスキャンはアクティブだが、利用者が**収集済みのデータベースを検索する行為**は対象への直接通信を伴わずパッシブである。

## 画面で確認できる情報

1. IPアドレスとASN（Autonomous System Number：自律システム番号）。
2. ホスティング事業者・組織（Cloudflare、AWS等）。
3. 国・都市などの概算位置情報。
4. 開放ポート、サービス、バージョン文字列、HTTP等のバナー。
5. `cdn` や、検出されたバージョンに既知脆弱性が一致する場合の `vuln` などのタグ。

[Shodan](https://www.shodan.io) ではホスト名（例：`tryhackme.com`）またはDNS照会で得たIP（教材例：`104.26.10.229`）を検索できる。基本検索はアカウント不要と教材は説明するが、一部の検索フィルターや統計パネルには無料アカウントへのログインが必要な場合がある。

## 検索フィルター

```text
hostname:tryhackme.com
org:"TryHackMe"
port:443 country:US
http.component:"wordpress"
product:Apache
product:nginx
```

| フィルター | 意味 |
|---|---|
| `hostname:` | ホスト名で絞り込む |
| `org:` | 組織名で絞り込む |
| `port:` | ポート番号で絞り込む |
| `country:` | 国コードで絞り込む |
| `http.component:` | 検出されたWeb技術で絞り込む |
| `product:` | 製品名で絞り込む |

公式リファレンス：[Search Query Fundamentals](https://help.shodan.io/the-basics/search-query-fundamentals)。Censys.ioも基本的な無料検索でホスト・証明書情報を参照でき、照合に役立つ。

## 防御者の視点

Shodanのアラートや定期的な確認で、未承認サーバー、放置されたテスト機、脆弱なサービス等の意図しない公開を発見する。位置情報は概算であり、バナーやバージョンの一致だけで脆弱性が確定するわけではない。取得データの鮮度にも注意する。

---

# 7. OSCP学習で重要なポイント

## ① 技術の重要事項

- 対象への直接接触を避けて公開情報を収集するのがパッシブ偵察。
- WHOIS/RDAPで登録・期限・ネームサーバー、DNSでレコード、CTログでサブドメイン、Shodanで公開サービスを調査する。
- 調査結果は攻撃面の理解に役立つが、**存在・稼働・脆弱性はそれぞれ別の事実**である。

## ② 覚えておくべきコマンドとオプション

```bash
whois tryhackme.com
dig @1.1.1.1 tryhackme.com A +short
dig @1.1.1.1 tryhackme.com MX
dig tryhackme.com TXT
nslookup -type=A tryhackme.com 1.1.1.1
nslookup -type=MX tryhackme.com 1.1.1.1
curl -s https://rdap.verisign.com/com/v1/domain/tryhackme.com | jq .
```

## ③ 試験対策として理解しておきたい動作原理

- 再帰リゾルバのキャッシュと権威DNSサーバーの正式な回答の違い。
- SOAのシリアル番号とセカンダリDNSの同期。
- TTL（秒）とMX優先順位（小さい方が高い）の違い。
- CT証明書のSANから未知のサブドメインが見つかる理由。
- Shodan検索がパッシブでもShodan自身の収集スキャンはアクティブである理由。

## ④ 間違えやすいポイント・注意事項

- 公開リゾルバへの通常DNS問い合わせは必ずしも暗号化されない。
- 対象の権威DNSへ直接問い合わせる場合は、教材が想定する「第三者公開リゾルバへの照会」とは通信相手が異なる。
- 既知ドメインの名前解決と、未知サブドメインの発見は異なる。
- IPやサブドメインを発見しても、許可スコープ外を直接スキャンしない。
- ドメイン期限、IP、証明書、Shodan結果は時期によって変わる。

## ⑤ 関連技術との比較

| 技術 | 得意なこと | 限界 |
|---|---|---|
| WHOIS/RDAP | ドメイン登録情報 | 個人情報の非公開化、履歴と現況の差 |
| dig/nslookup | 既知名のDNS照会 | 未知名を自動列挙しない |
| DNSDumpster | 公開DNS情報の集約・可視化 | すべてのサブドメインを網羅しない |
| crt.sh | 証明書に記録された名前の発見 | 証明書のない名前は見つからない場合がある |
| Shodan | 収集済みサービス・バナー検索 | データが古い可能性がある |
| Nmap | 対象に直接通信して状態を調べる | アクティブであり許可・スコープ確認が必要 |

---

# 8. 今回の学習内容の整理

## 重要概念と技術ごとの特徴

1. **Recon / OSINT**：公開情報から対象を理解する初期調査。
2. **Registrar / WHOIS / RDAP**：登録事業者と登録情報、現代的なHTTPS/JSON照会。
3. **Resolver / Authoritative DNS / TTL / SOA**：DNSの正式な回答とキャッシュ・同期。
4. **A / AAAA / MX / TXT / CNAME**：IP、メール、認証、別名の情報。
5. **SAN / CTログ**：証明書からドメイン・サブドメインを発見。
6. **Shodan / Censys**：第三者が収集した公開サービス情報の検索。
7. **Attack Surface / Dangling DNS**：公開サービスや参照切れレコードに伴うリスク。

## コマンド早見表

| 目的 | コマンド・操作 |
|---|---|
| WHOIS照会 | `whois tryhackme.com` |
| DNS A（従来） | `nslookup -type=A tryhackme.com` |
| DNS MX・サーバー指定（従来） | `nslookup -type=MX tryhackme.com 1.1.1.1` |
| DNS TXT（従来） | `nslookup -type=TXT tryhackme.com` |
| DNS A（推奨） | `dig tryhackme.com A` |
| DNS MX・サーバー指定（推奨） | `dig @1.1.1.1 tryhackme.com MX` |
| DNS TXT（推奨） | `dig tryhackme.com TXT` |
| RDAP | `curl -s https://rdap.verisign.com/com/v1/domain/tryhackme.com \| jq .` ※表内の `\|` はMarkdownの表記用エスケープ |
| CTログ | [crt.sh](https://crt.sh) で `%.tryhackme.com` |
| Shodan | [shodan.io](https://www.shodan.io) でホスト・製品・ポート等を検索 |

## 覚えておきたいポイント

- **許可されたスコープを守る**。パッシブ調査でも全体の活動が承認されていることを確認する。
- **時間とともに結果は変わる**。CloudflareのAnycast IPは変化し、サブドメインは増減し、登録者情報は非公開化され得る。
- 防御側ではShodan/Censysのアラート、CTログ、新しいMX・TXT等のDNS変更を監視する。

## 次の学習

- TryHackMe **DNS in Detail**：DNSを深く学ぶ。
- TryHackMe **Shodan.io**：公開サービス調査を深める。
- TryHackMe **Search Skills / OSINT**、外部の **OSINT Framework**：OSINTの範囲を広げる。

---

# 9. 復習チェックリスト

- [ ] パッシブとアクティブの違いを説明できる。
- [ ] 人への直接質問がアクティブ偵察に該当する理由を説明できる。
- [ ] WHOISのTCP/43とRDAPのHTTPS/JSONを比較できる。
- [ ] 登録日・有効期限・移管ロック・ネームサーバーを読み取れる。
- [ ] `dig` と `nslookup` でA、MX、TXTを照会できる。
- [ ] TTL、MX優先順位、SOAシリアル、非権威回答を説明できる。
- [ ] `dig @1.1.1.1` が自動的にDoH/DoTになるわけではないと理解している。
- [ ] DNSDumpsterとcrt.shの情報源と限界を説明できる。
- [ ] CTログのSANからサブドメインを発見できる理由を説明できる。
- [ ] Shodanのホスト・ポート・バナー・ASN・フィルターを理解している。
- [ ] Shodan検索とShodan自身のスキャンを区別できる。
- [ ] 調査結果の鮮度、スコープ、誤検知の可能性を確認できる。

---

## 出典・注記

- 学習内容：ユーザーが提示した **TryHackMe Passive Reconnaissance** の英文教材と、この会話内で行った日本語訳。
- 関連資料：[RFC 3912](https://www.ietf.org/rfc/rfc3912.txt)、[ICANN Lookup](https://lookup.icann.org/)、[crt.sh](https://crt.sh)、[Shodan Help](https://help.shodan.io/the-basics/search-query-fundamentals)。
- 例示した日時、IP、ドメイン情報、Shodanの画面・機能説明は教材時点の例であり、最新の実測結果を保証しない。
- **翻訳と補足の区別**：各章の「概要」「実行例」は教材内容の日本語訳・整理。「読み方」「注意」「OSCP学習で重要なポイント」「復習チェックリスト」は理解のための技術解説・補足。
