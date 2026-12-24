---
title: iPhone 版でできること
description: amate の iPhone 版の、いまの版の機能。
---

# iPhone 版でできること

この頁には、iPhone 版のいまの版にある機能だけを書きます。
Mac 版は[Mac 版と AMATE Desk](mac.md)に、開発中の機能は[開発中のもの](in-development.md)にあります。

## 会話

- 会話を一覧で見て、検索できます。
- 新しい会話を始め、文と添付を送れます。
- file・写真・動画を添付できます。カメラで撮って添付することもできます。
- 会話の名前を変えられます。
- アーカイブした会話を見られます。
- Web で始めた会話だけを出せます。
- 会話を fork できます。会話の side chat を開けます。
- 会話が使う agent と worker、裏で動く仕事を見られます。
- モデルと effort を選べます。
- 会話の activity log を見られます。
- 会話を共有できます。

## 声

- **Talk to AMATE:** AMATE と声で話す通話です。iOS は AMATE という名の通話として出します。
- **音声入力:** 文を打つ代わりに話せます。入力欄の下に、録音が OpenAI へ送られる旨の 1 行が出ます。

## More

More の画面から、workspace のほかの部分を開けます。

- コンテキスト（チャンネル、グループチャット、ワークスペースの設定）
- file
- 定期の仕事
- Webhook
- 接続と認証情報
- アプリ
- メモリ
- スキル
- 設定

Inbox・Calendar・Loops は、workspace が許すときだけ出ます。

## 設定

- 見た目（端末に合わせる・明るい・暗い・取り込んだテーマ）。
- AI のアカウント: 自分の Claude か ChatGPT のアカウントを workspace につなぎます。
- Slack のアカウント。
- 接続したアプリ。
- 既定のモデルと effort。

## 通知

- workspace が許すとき、アプリは通知の許可を求めます。
- 許すと、AMATE が会話で返事をしたときに通知が来ます。
- 通知をタップすると、その会話が開きます。
- 会話に結び付かない通知は出しません。

## workspace

- アプリは `https://app.amate.ai` の AMATE の portal にサインインします。
- アカウントのメニューから、別の workspace の住所に切り替えられます。住所は https に限ります。
- workspace を切り替えても、前の workspace のサインインは残ります。この端末への前の workspace の通知だけを止めます。前の workspace から抜けるときは、サインイン済みの一覧からサインアウトします。
