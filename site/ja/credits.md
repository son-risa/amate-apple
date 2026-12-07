---
title: 上流とライセンス
description: amate は qm の iOS 版から作り、MIT License で公開しています。
---

# 上流とライセンス

## ライセンス

amate for Apple platforms は [MIT License](https://github.com/son-risa/amate-apple/blob/main/LICENSE) で公開しています。

## qm

amate は [yc-software/qm](https://github.com/yc-software/qm) の iOS 版から作っています。

- repo は、qm の `ios/` を変えずに `upstream/qm-ios/` に写して持ちます。
- アプリは、その写しに小さなパッチを当てて組み立てます。
- qm から写したコードは、qm の MIT License のままです。著作権の表示は Copyright (c) 2026 QM contributors です。
- ライセンスの文は [`upstream/LICENSE-qm`](https://github.com/son-risa/amate-apple/blob/main/upstream/LICENSE-qm) にあります。

## Swift の package

アプリは次の package を組み込みます。版は [`Package.resolved`](https://github.com/son-risa/amate-apple/blob/main/Package.resolved) で固定しています。
それぞれのライセンスは、それぞれの repo にあります。

| package | 直接使うか |
|---|---|
| [WebRTC](https://github.com/stasel/WebRTC) | 使う |
| [swift-markdown-ui](https://github.com/gonzalezreal/swift-markdown-ui) | 使う |
| [SVGView](https://github.com/exyte/SVGView) | 使う |
| [NetworkImage](https://github.com/gonzalezreal/NetworkImage) | 使わない。ほかの package が使う |
| [swift-cmark](https://github.com/swiftlang/swift-cmark) | 使わない。ほかの package が使う |

## サインイン

AMATE の portal は、[rust-idp](https://github.com/son-risa/rust-idp) でサインインさせます。rust-idp は passkey でログインする OpenID Provider で、MIT License です。
