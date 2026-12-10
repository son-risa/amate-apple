---
title: サインインとデータ
description: amate のサインインのしかた、端末に残すもの、データの行き先。
---

# サインインとデータ

この頁は iPhone 版について書きます。Mac 版も同じしかたでサインインします。Mac 版が送るものは[Mac 版と AMATE Desk](mac.md#data)にあります。

## サインイン

サインインは、AMATE の portal のサインインの頁で行います。

1. アプリは、portal のサインインの頁を OS のブラウザの画面で開きます。
2. portal は passkey でサインインさせます。portal はこのために [rust-idp](https://github.com/son-risa/rust-idp) を使います。
3. portal は code を付けてアプリに戻します。
4. アプリは code を portal の session に引き換えます。引き換えには PKCE を使います。サインインを始めたアプリだけが code を使えます。
5. アプリは session を端末の Keychain に置きます。

- アプリは passkey を見ません。
- アプリは rust-idp と直接は話しません。
- サインインのブラウザは private な session です。サインアウトした後のサインインでは、passkey を求められます。
- session に refresh token はありません。portal が session を無効と答えたら、アプリはサインアウトします。

## サインアウト

サインアウトは、次を順に行います。

1. この端末への通知を止めるよう、workspace に頼みます。
2. このアカウントの下書きを端末から消します。
3. 端末の Keychain から session を消します。

サインアウトしても、portal 側の session は終わりません。

## 端末に残すもの

| 何を | どこに | いつ消えるか |
|---|---|---|
| portal の session | 端末の Keychain。この端末だけで使える | サインアウトしたとき |
| 送っていない下書き | アプリの保存場所。端末のロック中は守られる。backup に入らない | サインアウトしたとき |
| まだ送っていない添付 | アプリの保存場所。守られる。backup に入らない | アカウントを変えたとき |
| 録音・preview・upload 中の file | 一時の保存場所 | 要らなくなったとき。または iOS が一時の保存場所を片付けたとき |
| 設定（workspace の住所・見た目・テーマ・選んだモデル） | アプリの設定 | アプリを消したとき |

アプリは会話の履歴を残しません。
会話を開いたときに workspace から読みます。

## データの行き先

| 行き先 | 受け取るもの |
|---|---|
| AMATE の workspace（変えなければ `https://app.amate.ai`） | アプリでするすべて。文・添付・設定・入力した認証情報・端末の通知の token |
| OpenAI | 声の通話の間の、マイクの音と読み上げる文。端末から OpenAI へ直接つなぎます。 |
| OpenAI（workspace を通して） | 音声入力の録音。アプリは workspace へ送り、workspace が OpenAI へ送ります。 |
| Apple Push Notification service | Apple が AMATE の通知を端末に届けます。 |
| 画像の置き場 | workspace が示す住所の顔写真と、`logos.composio.dev` のアプリの logo。この要求は session も中身も運びません。 |
| 開いた頁 | サインイン・アプリやアカウントの接続・link はブラウザで開きます。その site の決まりに従います。 |

workspace への要求には、アプリの言語（英語か日本語）が付きます。workspace はその言語で答えられます。
