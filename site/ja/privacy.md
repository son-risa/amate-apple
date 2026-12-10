---
title: プライバシー
description: amate がデータをどう扱うか。
---

# プライバシー

この頁は、iPhone 版のアプリそのものがデータをどう扱うかを書きます。Mac 版は[Mac 版と AMATE Desk](mac.md#data)を見てください。
[qm の iOS 版のプライバシーポリシー](https://github.com/yc-software/qm/blob/main/ios/PRIVACY.md)をもとにし、amate が違う所を挙げます。
workspace の上でデータをどう持つかは、workspace を運用する人が決めます。

## 要点

- アプリには、分析・広告・追跡の仕組みがありません。
- 書いたものと添付は、AMATE の workspace へ送ります。
- 声の通話では、端末が OpenAI に直接つながります。
- 音声入力の録音は workspace へ送ります。workspace が OpenAI に送り、文にします。
- workspace が通知を許すとき、端末の通知の token を workspace へ送ります。

## qm と同じ所

qm のポリシーの次の部分は、amate でもそのまま当てはまります。

- workspace へ送るもの: サインイン・会話・添付・入力した認証情報・時間帯。
- 声の通話と音声入力。
- workspace が示す画像。
- 端末に残すものと、サインアウトで消えるもの。
- アプリは、配る人に何も送りません。Apple は、クラッシュの報告と TestFlight の感想を開発者に渡すことがあります。これは Apple の決まりに従います。
- アプリはデータを売りません。広告のために渡しません。

## amate が違う所

| 項目 | qm | amate |
|---|---|---|
| workspace | アプリを作る人が決める | `https://app.amate.ai` の AMATE の portal。別の https の住所に切り替えられる |
| サインインのブラウザ | Safari と cookie を分け合う | private な session を使う。Safari と cookie を分け合わない。アプリの接続は、分け合う session のまま |
| 通知 | 書いていない | workspace が許すとき、許可を求め、端末の通知の token を workspace へ送る。サインアウトでは、消すよう workspace に頼む |
| 言語 | iOS が言語の好みを要求に付ける | workspace へのすべての要求に、アプリの言語（英語か日本語）を付ける |
| 音声入力の案内 | 声の画面にだけ出す | 入力欄の下にも出す |

## 許可

アプリは、許可の要る機能を初めて使うときに許可を求めます。

- **マイク:** 音声入力と声の通話。
- **カメラ:** 写真を撮って添付する。
- **通知:** AMATE の返事の通知。workspace が許すときだけ。

どの許可も、iOS の設定のアプリで取り消せます。
アプリは、位置・連絡先・カレンダー・写真の全体への許可を求めません。

## 問い合わせ

アプリについての問いは、<https://github.com/son-risa/amate-apple/issues> に issue で出せます。
公開の issue に個人の情報を書かないでください。
workspace が持つデータについては、workspace を運用する人に問い合わせてください。
