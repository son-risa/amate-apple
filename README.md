# amate for Apple platforms

amate is the iPhone app of AMATE: the iOS client of [yc-software/qm](https://github.com/yc-software/qm), signed in to the AMATE portal at `https://app.amate.ai`.

It signs in through the portal's `/auth/desktop` and `/auth/desktop/redeem` (PKCE, callback `qm-desktop://auth/callback`); the portal itself signs people in with [rust-idp](https://github.com/son-risa/rust-idp). Its account menu can change the workspace to another https address. When the workspace allows it, the app registers the device's APNs token with AMATE (`api/push/device`, with the `aps-environment` of the build: `development` for Debug, `production` for Release), and tapping a reply notice opens its conversation. `Amate/AppDelegate.swift` is the app's notification delegate; a notice that carries no conversation is not shown.

Earlier builds also had an Approvals tab that approved rust-idp's CIBA sign-in requests with a passkey, with notices through Firebase Cloud Messaging. It was taken out on 2026-12-04 while no service sends such requests; rust-idp's web page `/ciba` still approves them. The last commit with it is b31d0bf.

A Mac version and computer use are in development.

## Website

The introduction to the app, in English and Japanese, is a small website whose source is in [`site/`](site/). It is not published yet.

- What the app does, sign-in and data, privacy, and what is in development: `site/en/` (English) and `site/ja/` (Japanese)
- The requirement lists (Japanese): [`site/requirements/`](site/requirements/README.md)

## Documents

- [docs/development.md](docs/development.md): generating the Xcode project, tests, translations, the screens in Japanese, and building the website
- [docs/upstream.md](docs/upstream.md): the upstream copy of qm, the patches, and updating upstream
- [docs/release.md](docs/release.md): sending a build to TestFlight
- [docs/routes.md](docs/routes.md): the requests the app sends to AMATE

## Layout

| Path | What it is |
|---|---|
| `Amate/` | The iOS app (SwiftUI). |
| `AmateTests/`, `AmateUITests/` | Unit tests, and a UI test that takes screenshots of the app in Japanese. |
| `project.yml`, `Package.resolved` | The Xcode project for [XcodeGen](https://github.com/yonaskolb/XcodeGen), and the pinned Swift packages. |
| `Configuration.xcconfig` | The AMATE portal the app signs in to (`QM_BASE_URL`). |
| `upstream/qm-ios/`, `patches/qm-ios/` | An unmodified copy of qm's iOS client, and the patches the app applies to it. |
| `scripts/` | Project generation, string checks, the fake workspace for UI tests, and the upstream update. |
| `site/` | The website and the requirement lists. |

## License

MIT (see `LICENSE`). Code copied from yc-software/qm stays under its MIT license (see `upstream/LICENSE-qm`).
