# amate for Apple platforms

amate is the iPhone app of AMATE: the iOS client of [yc-software/qm](https://github.com/yc-software/qm), signed in to the AMATE portal at `https://app.amate.ai`.

It signs in through the portal's `/auth/desktop` and `/auth/desktop/redeem` (PKCE, callback `qm-desktop://auth/callback`); the portal itself signs people in with [rust-idp](https://github.com/son-risa/rust-idp). Its account menu can change the workspace to another https address. When the workspace allows it, the app registers the device's APNs token with AMATE (`api/push/device`, with the `aps-environment` of the build: `development` for Debug, `production` for Release), and tapping a reply notice opens its conversation. `Amate/AppDelegate.swift` is the app's notification delegate; a notice that carries no conversation is not shown.

Earlier builds also had an Approvals tab that approved rust-idp's CIBA sign-in requests with a passkey, with notices through Firebase Cloud Messaging. It was taken out on 2026-12-04 while no service sends such requests; rust-idp's web page `/ciba` still approves them. The last commit with it is b31d0bf.

A macOS target comes later.

## Layout

| Path | What it is |
|---|---|
| `Amate/` | The iOS app (SwiftUI). |
| `AmateTests/` | Unit tests for the app target, run on the iOS simulator in CI. |
| `AmateUITests/` | A UI test that takes screenshots of the app in Japanese (see [Screens in Japanese](#screens-in-japanese)). |
| `project.yml` | The Xcode project, generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen). `Amate.xcodeproj` is not committed. |
| `Package.resolved` | The versions of every Swift package the app builds, their own dependencies included. XcodeGen copies it into the generated project, and CI and TestFlight build only these versions. |
| `Configuration.xcconfig` | The AMATE portal the app signs in to (`QM_BASE_URL`). |
| `upstream/qm-ios/` | An unmodified copy of the `ios/` directory of [yc-software/qm](https://github.com/yc-software/qm), first added with `git subtree` and updated by `scripts/pull-upstream.sh`. The app target does not build it directly: `scripts/prepare-qm.sh` (run by XcodeGen before it generates the project) copies `upstream/qm-ios/QM/` to `Generated/qm/QM/` and applies `patches/qm-ios/*.patch`; the app builds that copy, except `Info.plist`. Its tests (`QMTests/`) are not built. Files copied from it into the app name their upstream path and commit at the top. |
| `patches/qm-ios/` | Small changes to the upstream copy: `0001` removes `@main` from `QMApp.swift` and qm's `QMAppDelegate` (the app's `AppDelegate` takes over its work); `0002` makes qm's shared parts that take a `String` (the action button label, page heading, loading label and a few others, and `QMError.message`) look their text up in the string catalog; `0003` does the same for the screens' shared copy that qm passes as a `String` (the bottom bar, the tiles and section titles of More, the conversation list's sections and row labels, the message field's placeholder, picker options, connection rows, and the voice screen); `0004` does the same for the captions of the list rows of More (the inbox's state and priority, a file's kind, a scheduled task's interval, whether a webhook is on, an app's status and access) and the inbox's priority picker, as well as a webhook's signing-secret guidance and the default inbox source name "Email" (other source names are shown as they are); `0005` makes the app's sign-in open a private browser session, so signing in again after signing out asks for a passkey instead of reusing the browser's IdP session (connecting accounts such as Gmail keeps the shared session); `0006` names the voice call AMATE in the system call screen. `0007` adds a line under the message field's dictation saying that the recording goes to OpenAI, as qm's voice screen already does. `0008` stops showing a bare error code from the server (such as `not_found`): a 404 `not_found` says the item is no longer available, the other codes fall back to the status's sentence, and a conversation that answers 404 offers the conversation list instead of a retry. `0009` sends `Accept-Language` with every request to AMATE, in the language the app itself runs in (Japanese or English), so the server can word its error messages in it. `0010` replaces the gear of the account menu with the signed-in person's initial in a circle (the display name's first character, or the account's before its `@`), colored from the account so it stays the same across launches, and puts the account under the name in the menu's first row. A patch that no longer applies stops the build. |
| `upstream/LICENSE-qm` | The MIT license of yc-software/qm. |
| `scripts/pull-upstream.sh` | Replaces `upstream/qm-ios/` with the `ios/` tree of the latest upstream `main` and commits it. Only file contents are copied; upstream commit messages are not read. |

### Updating upstream

The upstream copy is shipped code: it runs as the app itself and reads its keychain. Update it on a branch and review the diff before merging, as for any other change.

After committing, `scripts/pull-upstream.sh` applies the patches and runs the string check. When a patch no longer applies, edit the upstream file in a scratch copy and write the patch again with `diff -u a/QM/<file> b/QM/<file>`.

## Translations

The English text is the key, as in AMATE's web app. Japanese goes in `Amate/Localizable.xcstrings` and `Amate/InfoPlist.xcstrings` (permission prompts). Add them with `scripts/add-strings.py <catalog> <additions.json>`, which keeps the layout of the file. The product is called AMATE on screen: a qm string that says "QM" gets an `en` value and a `ja` value that say AMATE instead.

`scripts/check-strings.py` (CI runs it) reads the keys from the Swift sources and fails when the number of translated upstream keys drops below `scripts/strings-floor.txt`, when a "QM" string has no AMATE values, when a Japanese value breaks AMATE's style (full-width brackets, no dash the English lacks, サーバ not サーバー), when placeholders differ from the key, or when a key of amate's own code is also an upstream key. Raise the floor when you add translations. The check finds keys with regular expressions and does not know the type of an interpolation (`%@` or `%lld`), so a translation it counts may still not show; look at the screens in Japanese on a device to be sure. Text that qm builds as a `String` (most of its error messages, and strings put together from parts) stays English unless a patch routes it through the catalog with `Bundle.main.localizedString(forKey:value:table:)`, as `0002` to `0004` do (not `LocalizedStringKey(String)`, which reads Markdown). The check reads the literals passed to those lookups and to `String(localized:)`, and those the voice screen puts in its status line (`status =`, `closingStatus =`, `fail(`); a key that reaches a lookup only through a variable (an array of picker options, a `return` in a computed property) is listed as found in no source and is not counted toward the floor.

## Build

CI builds on GitHub Actions (`.github/workflows/ci.yml`). To build on a Mac with Xcode:

```sh
brew install xcodegen && xcodegen generate
open Amate.xcodeproj
```

The TestFlight workflow (`.github/workflows/testflight.yml`, run by hand) archives the app and uploads it to App Store Connect. It signs with an App Store Connect API key kept as secrets `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_P8` of the `testflight` environment, which admits runs from `main` only, and numbers each build with the workflow's run number. Automatic signing makes a new Apple Development certificate named "Created via API" on every clean runner, and the account refuses new certificates after about ten, so the last step (`scripts/revoke-ci-certificates.py`) revokes the development certificates with that name; certificates made on people's Macs and Apple's cloud-managed distribution certificate are left alone. The app icon is the placeholder set `AmateIcon` in `Amate/Assets.xcassets`; qm's asset catalog has its own `AppIcon`, which is not used.

- The API key needs the Admin role: exporting signs with a cloud-managed distribution certificate.
- The app record for `jp.co.sonrisa.amate` must exist in App Store Connect.
- The workflow runs only on main. To retry a failed run, start a new one instead of re-running it: a re-run keeps the run number, and App Store Connect refuses a build number it already has.
- Each run makes a new Apple Development certificate for the archive, since the runner starts empty. If they pile up under Certificates (made via API), keep one in the environment as a PKCS #12 secret and import it before archiving.

### Screens in Japanese

`AmateUITests` launches the app in Japanese, signed in to a fake workspace, and opens the app's main screens: the conversation list, a conversation, a new chat, search, the account menu, More and each screen under it. It never touches a real sign-in.

- `scripts/fake-qm-server.py` is the fake workspace (Python standard library only). CI starts it on port 8765 before `xcodebuild test`. It answers the portal API with made-up English data and logs every request; a path it does not know gets 404 and a `404 GET /path` line in the log.
- In Debug builds, `Amate/AmateApp.swift` saves a session for the workspace when launched with `-workspaceOrigin http://localhost:8765 -AmateUITestSession <token>`. Release builds leave that code out.
- A screen that does not open is written down and skipped, so the test fails only if the app crashes.
- CI uploads the artifact `ui-screens`: a screenshot (`.png`), the accessibility tree (`.txt`) and its labels (`.labels.txt`) for each screen, `summary.txt` (screens shown and missed), `fake-qm-server.log`, and `english.txt`, which counts per screen the labels still in English and those that say QM. A label is split into the parts VoiceOver and qm join (`、`, `, ` and ` · `) and counts when one part is English and not data, even if other parts are Japanese ("Notes, 未読, Needs attention" counts). Data is text the fake workspace returns (except a string that is also a key of the string catalog, such as the server's "Personal", which counts when it shows in English), a product or service name (AMATE, Slack, Gmail, GitHub and so on), a file size or an email address. The app's own label and single-word image labels (symbol and asset names) are left out.
- `scripts/check-ui-english.py` (the last step of CI) fails when a screen counts more than `scripts/ui-english-ceiling.txt` allows, when a label says QM (the ceiling is 0; a label that cannot be fixed would get a higher number with its reason as a comment), or when a screen is missing. When a change shows less English, it prints the lower numbers; write them into the ceiling file.

## License

MIT (see `LICENSE`). Code copied from yc-software/qm stays under its MIT license (see `upstream/LICENSE-qm`).
