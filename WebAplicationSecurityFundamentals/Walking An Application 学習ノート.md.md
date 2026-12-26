# Walking An Application | 手動Webアプリケーション調査

> TryHackMe学習ノート / OSCP復習用。ブラウザだけで調査する基本手順を整理。

## 目次
1. [調査の全体像](#1-調査の全体像)
2. [ページソースの確認](#2-ページソースの確認)
3. [Inspector](#3-inspector要素の検証)
4. [Debugger / Sources](#4-debugger--sources)
5. [Network](#5-network)
6. [Storage](#6-storage)
7. [OSCPで意識する点](#7-oscpで意識する点)
8. [復習チェックリスト](#8-復習チェックリスト)

## 1. 調査の全体像

最初にサイトを手動で巡回し、**機能・URL（エンドポイント）・入力欄・動作**を記録する。ログイン、登録、パスワードリセット、問い合わせ、ファイルアップロード、アカウント編集、記事IDなどに注目。

| 機能例 | URL例 | 見るべき点 |
|---|---|---|
| ニュース記事 | `/news/article?id=1` | IDパラメータ、閲覧制限 |
| 問い合わせ | `/contact` | 入力欄、送信先、レスポンス |
| ログイン・登録 | `/customers/login`, `/customers/signup` | 認証・セッションの扱い |
| チケット作成 | `/customers/ticket/new` | 入力欄、ファイルアップロード |
| アカウント | `/customers/account` | 変更可能な項目、認可 |

## 2. ページソースの確認

**操作**：ページを右クリック →「ページのソースを表示」。またはURLの前に `view-source:` を付ける。

```text
view-source:https://example.com/
```

**探すもの**
- `<!-- ... -->`：開発者コメント、作業メモ、別ページのURL。
- `<a href="/path">`：画面上では気づきにくいリンク。
- CSS・JS・画像の参照先：公開ディレクトリやファイル名。
- フレームワーク名とバージョン：古い版や既知の問題を調べる手がかり。
- **Directory Listing**：ディレクトリ内のファイルが一覧表示され、バックアップや設定ファイルが露出していないか。

**注意**：ソースに見えるHTMLコメントは秘密情報の保管場所ではない。古いバージョンであるだけで脆弱性が確定するわけではない。

## 3. Inspector（要素の検証）

**操作**：調べたい要素を右クリック →「検証（Inspect）」→ HTML要素とCSSを確認・編集。

**演習の流れ**
1. Newsのプレミアム記事に重なる通知を右クリックして検証。
2. `div.premium-customer-blocker` を選択。
3. CSSの `display: block` を `display: none` に変更。
4. 通知が消え、下の内容を確認できる。

```css
display: none;
```

**原理**：CSSは表示を制御するだけ。既にブラウザに送られた情報は、非表示でもHTML内に存在し得る。編集は**自分のブラウザだけ**に反映され、通常は再読み込みで戻る。サーバー側の認可とは別物。

追加で確認する属性：`hidden`、`disabled`、`readonly`、`<input type="hidden">`。

## 4. Debugger / Sources

JavaScriptのソースと実行の流れを確認する機能。Firefox/Safariでは **Debugger**、Chrome/Edgeでは **Sources** に相当。

**演習の流れ**
1. Contactページで開発者ツール → Debugger/Sources。
2. `assets/flash.min.js` を開く。
3. `{ }`（Pretty Print）で整形する。
4. 末尾の `flash['remove']();` を探す。
5. その行（教材では110行目）をクリックして**ブレークポイント**を設定。
6. ページを更新すると、赤いポップアップを消す処理の前で停止し、内容を確認できる。

```javascript
flash['remove']();
```

- **Minification（最小化）**：空白・改行などを削りファイルを小さくする。
- **Obfuscation（難読化）**：コードを意図的に読みにくくする。
- **Pretty Print**：書式を整えるが、難読化そのものを完全には解除しない。
- **Breakpoint**：指定行でJavaScript実行を一時停止する。

## 5. Network

**操作**：開発者ツール → Network → ページを再読み込み。必要ならゴミ箱アイコンで記録を消去。

**演習の流れ**
1. Contactフォームに入力し「Send Message」を押す。
2. Networkに新しく現れる `contact-msg` 通信を選択。
3. **Headers / Payload / Cookies / Response** などを確認。
4. Responseに返された内容や送信先エンドポイントを確認する。

| 確認欄 | 見る内容 |
|---|---|
| Request URL / Method | どこへ、GET/POSTなど何で送ったか |
| Headers | Content-Typeなどの通信情報 |
| Payload | 送信したフォーム値・JSON |
| Cookies | 通信に付随するCookie |
| Status / Response | 結果コードとサーバーの応答 |

**AJAX**：ページ全体を再読み込みせず、裏側でサーバーとデータを送受信する仕組み。画面に見えないAPI通信も調査対象。

## 6. Storage

**操作**：演習サイトでアカウント作成（教材例：`http://10.49.166.56/customers/signup`）→ 開発者ツールの Storage（Edge/Chromeでは通常 Application 内）→ 保存領域を確認。

| 保存先 | 特徴 |
|---|---|
| Local Storage | ブラウザ終了後も原則保持。JavaScriptからアクセス可能 |
| Session Storage | タブ単位の一時保存。JavaScriptからアクセス可能 |
| Cookies | セッションIDや設定値など。送信条件・保護属性がある |
| Cache Storage | 画像・スクリプト・API応答などのキャッシュ |

**Cookieの重要属性**

| 属性 | 役割 |
|---|---|
| `HttpOnly` | JavaScriptからCookieを読み取れないようにする（XSSの影響軽減） |
| `Secure` | HTTPSでのみCookieを送信 |
| `SameSite` | クロスサイトでの送信を制御（CSRFの軽減） |

確認事項：セッション識別子の扱い、認証関連データの保存先、属性の設定。これらの属性だけでXSS・CSRFが完全に防げるわけではない。

## 7. OSCPで意識する点

- **観察 → 機能とエンドポイントの列挙 → 通信と保存データの確認 → 仮説の検証**という順序を意識する。
- クライアント側の表示制御（CSS/JavaScript）と**サーバー側の認証・認可**を区別する。
- `id=1` のようなパラメータ、非表示要素、コメント、公開ディレクトリ、バックアップ、バージョン情報を見逃さない。
- リクエストだけでなく**レスポンス**も確認する。
- 手動調査で得た事実と「脆弱性の可能性」を混同しない。検証は許可された環境で行う。

## 8. 復習チェックリスト

- [ ] サイトを巡回して機能・URL・入力欄を一覧化できる
- [ ] `view-source:` でコメントと隠れたリンクを探せる
- [ ] Inspectorで要素を選び `display: none` に変更できる
- [ ] Pretty PrintとブレークポイントでJS実行を停止できる
- [ ] Networkでフォーム送信先、Payload、Responseを確認できる
- [ ] StorageでLocal/Session StorageとCookieを見分けられる
- [ ] `HttpOnly` / `Secure` / `SameSite` の役割を説明できる
- [ ] クライアント側の変更がサーバー側の権限制御を意味しないと説明できる

---
出典：TryHackMe「Walking An Application」Task 1〜8の学習内容を基に整理。フラグそのものや演習問題の解答は省略。
