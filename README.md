# amate for Apple platforms

amate is an iPhone app for approving sign-in requests from [rust-idp](https://github.com/son-risa/rust-idp).
When a service asks rust-idp to sign you in through CIBA, amate shows the request and lets you approve it with a passkey or reject it.

The first version only approves. It checks for new requests every 5 seconds while the list is on screen; push notifications come later, as do more screens and a macOS target.

## Layout

| Path | What it is |
|---|---|
| `Amate/` | The iOS app (SwiftUI). |
| `AmateTests/` | Unit tests for the app target, run on the iOS simulator in CI. |
| `Packages/AmateCore/` | Sign-in and API code shared by the app targets: OpenID discovery, authorization code with PKCE, token requests and refresh, and rust-idp's approval endpoints. |
| `project.yml` | The Xcode project, generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen). `Amate.xcodeproj` is not committed. |
| `Configuration.xcconfig` | Which rust-idp to sign in to: issuer, client ID and redirect URI. |
| `upstream/qm-ios/` | An unmodified copy of the `ios/` directory of [yc-software/qm](https://github.com/yc-software/qm), first added with `git subtree` and updated by `scripts/pull-upstream.sh`. It is not built. Files copied from it into the app name their upstream path and commit at the top. |
| `upstream/LICENSE-qm` | The MIT license of yc-software/qm. |
| `scripts/pull-upstream.sh` | Replaces `upstream/qm-ios/` with the `ios/` tree of the latest upstream `main` and commits it. Only file contents are copied; upstream commit messages are not read. |

## Build

CI builds on GitHub Actions (`.github/workflows/ci.yml`). To build on a Mac with Xcode:

```sh
swift test --package-path Packages/AmateCore
brew install xcodegen && xcodegen generate
open Amate.xcodeproj
```

The TestFlight workflow (`.github/workflows/testflight.yml`, run by hand) archives the app and uploads it to App Store Connect. It signs with an App Store Connect API key kept as secrets `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_P8` of the `testflight` environment, which holds each run until a reviewer approves it, and numbers each build with the workflow's run number. The app icon in `Amate/Assets.xcassets` is a placeholder.

- The API key needs the Admin role: exporting signs with a cloud-managed distribution certificate.
- The app record for `jp.co.sonrisa.amate` must exist in App Store Connect.
- The workflow runs only on main. To retry a failed run, start a new one instead of re-running it: a re-run keeps the run number, and App Store Connect refuses a build number it already has.
- Each run makes a new Apple Development certificate for the archive, since the runner starts empty. If they pile up under Certificates (made via API), keep one in the environment as a PKCS #12 secret and import it before archiving.

Signing in uses the public client set in `Configuration.xcconfig`. Each sign-in opens a private browser session that keeps no rust-idp session afterwards, so it always asks for a passkey; signing out also revokes the tokens at rust-idp's revocation endpoint. rust-idp binds its tokens to a DPoP key (RFC 9449), which the app keeps in the keychain with the tokens. The redirect URI is a claimed https URL, so its domain must serve an `apple-app-site-association` file listing this app. Approving signs rust-idp's challenge with a passkey for the issuer's host, so that host's `apple-app-site-association` must list the app under `webcredentials`.

## License

MIT (see `LICENSE`). Code copied from yc-software/qm stays under its MIT license (see `upstream/LICENSE-qm`).
