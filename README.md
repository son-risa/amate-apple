# amate for Apple platforms

amate is the iPhone app of AMATE: it approves sign-in requests from [rust-idp](https://github.com/son-risa/rust-idp) and runs the AMATE workspace.
When a service asks rust-idp to sign you in through CIBA, amate shows the request and lets you approve it with a passkey or reject it.

The app has two tabs.

- **Approvals** checks for new requests every 5 seconds while the list is on screen; push notifications come later.
- **AMATE** is the iOS client of [yc-software/qm](https://github.com/yc-software/qm), signed in to the AMATE portal at `https://app.amate.ai`. It signs in on its own through the portal's `/auth/desktop` and `/auth/desktop/redeem` (PKCE, callback `qm-desktop://auth/callback`), so its session is separate from the Approvals tab's rust-idp tokens. Logging out of one tab does not log out of the other. Unlike the Approvals tab, it signs in with the shared browser session, so a portal login through rust-idp may stay in Safari. Its account menu can change the workspace to another https address.

A macOS target comes later.

## Layout

| Path | What it is |
|---|---|
| `Amate/` | The iOS app (SwiftUI). |
| `AmateTests/` | Unit tests for the app target, run on the iOS simulator in CI. |
| `Packages/AmateCore/` | Sign-in and API code shared by the app targets: OpenID discovery, authorization code with PKCE, token requests and refresh, and rust-idp's approval endpoints. |
| `project.yml` | The Xcode project, generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen). `Amate.xcodeproj` is not committed. |
| `Configuration.xcconfig` | Which rust-idp to sign in to (issuer, client ID and redirect URI), and the AMATE portal for the AMATE tab (`QM_BASE_URL`). |
| `upstream/qm-ios/` | An unmodified copy of the `ios/` directory of [yc-software/qm](https://github.com/yc-software/qm), first added with `git subtree` and updated by `scripts/pull-upstream.sh`. The app target builds `upstream/qm-ios/QM/` as it is, except `QMApp.swift` (replaced by `Amate/QMRoot.swift`, without `@main`) and `Info.plist`. Its tests (`QMTests/`) are not built. Files copied from it into the app name their upstream path and commit at the top. |
| `upstream/LICENSE-qm` | The MIT license of yc-software/qm. |
| `scripts/pull-upstream.sh` | Replaces `upstream/qm-ios/` with the `ios/` tree of the latest upstream `main` and commits it. Only file contents are copied; upstream commit messages are not read. |

### Updating upstream

The upstream copy is shipped code: it runs in the same app as the Approvals tab and can read the same keychain. Update it on a branch and review the diff before merging, as for any other change.

`Amate/QMRoot.swift` is a copy of `upstream/qm-ios/QM/QMApp.swift` without `@main`. When an update changes `QMApp.swift`, carry the change into `QMRoot.swift` and move the commit named at its top; `scripts/pull-upstream.sh` says so when it happens.

## Build

CI builds on GitHub Actions (`.github/workflows/ci.yml`). To build on a Mac with Xcode:

```sh
swift test --package-path Packages/AmateCore
brew install xcodegen && xcodegen generate
open Amate.xcodeproj
```

The TestFlight workflow (`.github/workflows/testflight.yml`, run by hand) archives the app and uploads it to App Store Connect. It signs with an App Store Connect API key kept as secrets `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_P8` of the `testflight` environment, which holds each run until a reviewer approves it, and numbers each build with the workflow's run number. The app icon is the placeholder set `AmateIcon` in `Amate/Assets.xcassets`; qm's asset catalog has its own `AppIcon`, which is not used.

- The API key needs the Admin role: exporting signs with a cloud-managed distribution certificate.
- The app record for `jp.co.sonrisa.amate` must exist in App Store Connect.
- The workflow runs only on main. To retry a failed run, start a new one instead of re-running it: a re-run keeps the run number, and App Store Connect refuses a build number it already has.
- Each run makes a new Apple Development certificate for the archive, since the runner starts empty. If they pile up under Certificates (made via API), keep one in the environment as a PKCS #12 secret and import it before archiving.

Signing in uses the public client set in `Configuration.xcconfig`. Each sign-in opens a private browser session that keeps no rust-idp session afterwards, so it always asks for a passkey; signing out also revokes the tokens at rust-idp's revocation endpoint. rust-idp binds its tokens to a DPoP key (RFC 9449), which the app keeps in the keychain with the tokens. The redirect URI is a claimed https URL, so its domain must serve an `apple-app-site-association` file listing this app. Approving signs rust-idp's challenge with a passkey for the issuer's host, so that host's `apple-app-site-association` must list the app under `webcredentials`.

## License

MIT (see `LICENSE`). Code copied from yc-software/qm stays under its MIT license (see `upstream/LICENSE-qm`).
