---
title: Upstream and license
description: amate is built from qm's iOS client, under the MIT License.
---

# Upstream and license

## License

amate for Apple platforms is released under the [MIT License](https://github.com/son-risa/amate-apple/blob/main/LICENSE).

## qm

amate is built from the iOS client of [yc-software/qm](https://github.com/yc-software/qm).

- The repository keeps an unmodified copy of qm's `ios/` directory in `upstream/qm-ios/`.
- The app builds that copy with a few small patches applied.
- Code copied from qm stays under qm's MIT License, Copyright (c) 2026 QM contributors.
- The license text is in [`upstream/LICENSE-qm`](https://github.com/son-risa/amate-apple/blob/main/upstream/LICENSE-qm).

## Swift packages

The app builds these packages, at the versions pinned in [`Package.resolved`](https://github.com/son-risa/amate-apple/blob/main/Package.resolved).
Each is under its own license, in its repository.

| Package | Used directly |
|---|---|
| [WebRTC](https://github.com/stasel/WebRTC) | Yes |
| [swift-markdown-ui](https://github.com/gonzalezreal/swift-markdown-ui) | Yes |
| [SVGView](https://github.com/exyte/SVGView) | Yes |
| [NetworkImage](https://github.com/gonzalezreal/NetworkImage) | No, a dependency of another package |
| [swift-cmark](https://github.com/swiftlang/swift-cmark) | No, a dependency of another package |

## Sign-in

The AMATE portal signs people in with [rust-idp](https://github.com/son-risa/rust-idp), a passkey-first OpenID Provider under the MIT License.
