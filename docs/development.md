# Development

How to build amate on a Mac, and the checks CI runs.

## Generate the Xcode project

The Xcode project is generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen) from `project.yml`. `Amate.xcodeproj` is not committed.

```sh
brew install xcodegen && xcodegen generate
open Amate.xcodeproj
```

XcodeGen runs two scripts around the generation (`project.yml`):

- Before: `scripts/prepare-qm.sh` copies `upstream/qm-ios/QM/` to `Generated/qm/QM/` and applies `patches/qm-ios/*.patch`. The app builds that copy, except `Info.plist`. A patch that no longer applies stops the build. See [upstream.md](upstream.md).
- After: `scripts/place-package-resolved.sh` puts the committed `Package.resolved` where Xcode reads it, so every package builds at the versions pinned there. After changing a package version in `project.yml`, resolve in Xcode and copy the new file back to the repository root.

The portal the app signs in to is `QM_BASE_URL` in `Configuration.xcconfig`.

## The Mac app

The `AmateMac` target (scheme `AmateMac`, macOS 15 or later) is a menu bar app. It signs in to the same portal and signs out, and takes a quick request from any app. Its windows are a small welcome window (`AmateMac/WelcomeView.swift`) and the quick request panel (`AmateMac/QuickAskPanel.swift`).

- Its own code is in `AmateMac/`, its tests in `AmateMacTests/`.
- The welcome window opens when the running app is opened again (from Finder, Launchpad or Spotlight), and at launch when no session is saved. It points to the menu bar icon, which can be hidden behind the camera housing, and offers sign-in. `MacAppDelegate` decides when; it stays closed when the app hosts the unit tests.
- Option-Command-A (or Control-Option-Command-A or Option-Space, chosen in the menu and kept in `UserDefaults`) opens the quick request panel over the app in front; signed out, it opens the welcome window. The shortcut is registered with Carbon's `RegisterEventHotKey` (`AmateMac/HotKey.swift`), which needs no Accessibility or Input Monitoring permission. When another app holds the shortcut, the menu says so.
- Command-V or a drop puts an image on the next request (`QuickAsk.attachImage`): `AmateMac/ImageShrink.swift` makes it a JPEG of at most 2,000 pixels a side and 5,000,000 bytes, the most AMATE shows the assistant, and `AmateMac/BlobUpload.swift` sends it to `api/blobs` before the turn names it. Command-V takes image files copied in Finder, or image data only when no text is copied with it (`PastedImages` in `AmateMac/QuickAskPanel.swift`); text is pasted into the field. Files over 50,000,000 bytes and images over 100 million pixels are refused before they are decoded.
- The panel's window button opens the system content picker (`SCContentSharingPicker`, `AmateMac/ScreenPicker.swift`); the window or display the person picks is captured once with `SCScreenshotManager`, at most 2,000 pixels on its longest side, and attached like a pasted image. AMATE's own windows are left out of the picker's list, and the panel is hidden while the picker is open, so it neither covers the picker nor shows in a picture of the whole screen; it comes back when the picker ends.
- Services > Ask AMATE (`NSServices` in `project.yml`, `AmateMac/ServicesProvider.swift`) opens the panel with the text selected in another app (signed out, the text waits until the panel opens after signing in), so no permission to read other apps is needed. The text goes as `surfaceBriefing.state`, which AMATE gives the assistant as reference data rather than instructions, cut at 20,000 UTF-16 units; the request says how many characters went with it. The item has no shortcut; people can set one in System Settings > Keyboard > Keyboard Shortcuts > Services.
- The panel is a non-activating `NSPanel`, so the app in front keeps its place and selection. Each time it opens it starts a new conversation (`web:<user>:<uuid>`); what is typed while it stays open continues that conversation (`midTurn: "queue"`). The reply streams in from the run's events; Stop sends an abort signal; Open in Browser opens the conversation in the web app. Closing the panel stops reading, not the request. Approvals are answered in the browser.
- The panel takes the height of its SwiftUI content, measured with `onGeometryChange`, on the next turn of the main queue (`QuickAskPanel.requestHeight`), and ignores changes under half a point. The `NSHostingView` has no sizing options and sits in a plain content view by its autoresizing mask, so it never sets the window's size limits or resizes the window from constraints during layout, which made AppKit lay the window out again and again until it threw.
- Once the reply has stopped coming, Copy (Shift-Command-C, so Command-C stays with the field) puts it on the pasteboard as the panel shows it: the text without the inline Markdown marks (`QuickAskView.plainText`). When it has a Markdown table, Copy as Table puts only its tables there as tab-separated text, which a spreadsheet splits into cells (`ReplyTable` in `AmateMac/ReplyTable.swift`): the alignment row is left out, each cell loses its Markdown marks, `\|` becomes `|`, tabs and `<br>` in a cell become spaces, and a cell a spreadsheet would read as a formula (starting with `=` or `@`, or with `+` or `-` before anything but a number) gets a leading `'`. As in GitHub's Markdown, a table ends at an empty line, so a second table or a line with a `|` right under it, with no empty line between, is copied as more rows. Tables in code blocks are left out; tables in quotes and lists are not found.
- It builds seven of qm's files from `Generated/qm/QM/`: `APIClient.swift`, `SignIn.swift`, `WebAuthentication.swift`, `SessionVault.swift`, `Models.swift`, `Log.swift` and `EventStreamDecoder.swift`. This set (AmateKit) is listed under `includes` in `project.yml`. The same files are in both targets rather than in a framework or package, because qm's types are internal and a module of their own would need a large patch making them public. `0010` (see [upstream.md](upstream.md)) leaves out the parts of three of them that need the iOS screens.
- The test target also builds the iOS tests that use only those files (listed under `includes`); a test that needs the iOS app is inside `#if os(iOS)`.
- It is sandboxed and may connect to the network (outgoing only). It has no App Group yet.
- It keeps the session in the data protection keychain, as iOS does (`0011`, see [upstream.md](upstream.md)). That keychain needs the application identifier that App Store signing gives; an ad-hoc build gets -34018 (`errSecMissingEntitlement`). CI's test build therefore sets `AMATE_KEYCHAIN_CONDITION=AMATE_FILE_KEYCHAIN`, which keeps the session in the file-based keychain, so the tests run that path. The Release build in CI compiles the data protection path, and only a TestFlight build runs it. A local build signed without a provisioning profile needs the same setting. `KeychainProbeTests` prints the status a data protection keychain write gets, as a `KEYCHAIN-PROBE` line in the CI log.
- An item the file-based keychain may hold from an earlier build is left alone: the app neither reads, moves nor deletes it. No build has been given to anyone yet; ad-hoc builds on CI runners write one, and so can a local Debug build. Touching an item made under another signature can make macOS ask for the login password.
- It has the iOS app's bundle identifier, so the two are one purchase on the App Store. Its icon (`AmateMac/Assets.xcassets`) is the iOS placeholder in the Mac shape.
- It sends `X-QM-Client: ios`, as the iOS app does.

## AMATE Desk

`AmateDesk` (scheme `AmateDesk`, macOS 15 or later) is a second menu bar app that will read other apps' screens for AMATE. Reading other apps needs the Accessibility and Screen Recording permissions, which a sandboxed app cannot have, so it is a separate app outside the sandbox. It is signed with Developer ID and notarized, and given out on GitHub Releases rather than TestFlight (see [release.md](release.md#amate-desk)). It has no network access of its own and keeps no secrets; it does not build qm's files. It only reads: AMATE passes it one step at a time (look at the front window, scroll, or select an element) for an app the person listed in AMATE Desk (`DeskReadRequest` in `Shared/DeskLink.swift`).

- Its code is in `AmateDesk/`, its tests in `AmateDeskTests/`. The types both apps use are in `Shared/DeskLink.swift`, built into both targets.
- It ships desk (`upstream/qm-desk/`, see [upstream.md](upstream.md#desk)) at `Contents/MacOS/desk`, so macOS gives desk the app's permissions. `scripts/build-desk.sh` must run before the app is built: `scripts/embed-desk.sh`, a build phase, copies the binary in and signs it with the app's identity and the hardened runtime, and stops the build when it is missing.
- desk can also type, click, press menu items, listen to the microphone and transcribe. AMATE Desk starts it only with the commands in `DeskCommand` (`AmateDesk/DeskProcess.swift`), `permissions` and `serve` (`serve` takes any command on its input; `ReadPlanTests` checks the only lines AMATE Desk writes to it); `DeskProcessTests` fails when a command outside the reading ones is added. `scripts/check-desk-app.py` (run by CI and by the release workflow) fails when the app has an entitlement other than the App Group (none for the microphone), when the app or desk lacks the hardened runtime, which keeps the microphone closed without that entitlement, or when the Info.plist asks for the microphone or camera.
- It runs as a launchd agent registered with `SMAppService.agent`. `scripts/embed-desk.sh` writes the agent's property list to `Contents/Library/LaunchAgents/jp.co.sonrisa.amate.desk.plist`: it starts the app with `--agent` at login and vends a Mach service named `<team>.jp.co.sonrisa.amate.desk`. Both apps carry the App Group `<team>.jp.co.sonrisa.amate`, which lets the sandboxed AMATE look the service up. The team comes from `DEVELOPMENT_TEAM` when the apps are built (`AmateTeamIdentifier` in their Info.plist); CI's unsigned builds have none, and then neither app offers or looks up the service.
- Each side checks the other's code signature (`setCodeSigningRequirement`): AMATE Desk accepts AMATE signed by the App Store or by TestFlight (each with its own Apple certificate, which does not name the team, so it also checks the `com.apple.developer.team-identifier` entitlement) or by the team, and AMATE accepts AMATE Desk signed by the team. AMATE can ask for the status, pass one reading step and stop what is running, which pauses AMATE Desk until the person resumes it there (`DeskLinkService`); the list of apps and the permissions can only be changed in AMATE Desk.
- Opened from Finder, the app shows a menu with the permissions desk reports (Accessibility and Screen Recording), whether it is allowed to run in the background, and buttons to ask for the permissions, open the settings and allow it in the background. AMATE Desk asks for the two permissions itself (`AXIsProcessTrustedWithOptions`, `CGRequestScreenCaptureAccess`) and never runs `desk permissions --prompt`, which would also ask for Input Monitoring; it neither asks for Input Monitoring nor needs it to be ready. It registers the agent only from the Applications folder. Once the agent is allowed, opening the app again says it is running in the menu bar and quits, so only the agent's icon stays.
- AMATE's menu has Check AMATE Desk, which asks the agent and shows whether it is not running, needs setting up or is ready (`AmateMac/DeskLinkClient.swift`).
- Whether the agent's process gets the permissions, and whether TestFlight's AMATE reaches the service, can only be seen on a Mac with the signed builds; CI checks neither.

## Tests

CI (`.github/workflows/ci.yml`) runs on every pull request and on pushes to `main`. In order, it:

1. generates the project with XcodeGen;
2. checks the string catalogs (`scripts/check-strings.py`);
3. starts the fake workspace (`scripts/fake-qm-server.py`) on port 8765;
4. runs `xcodebuild test` on an iPhone simulator. This runs `AmateTests` (unit tests) and `AmateUITests` (the screens in Japanese);
5. collects the screens and uploads them as the artifact `ui-screens`;
6. builds the Release configuration without signing;
7. checks the English left on the screens (`scripts/check-ui-english.py`).

After the tests, `scripts/check-test-count.py` reads the result bundle and fails when fewer tests ran than `scripts/tests-floor-ios.txt` (unit and UI tests together) says. Raise the floor when you add tests.

The job `mac`, beside it, generates the project, runs `xcodebuild test` for the scheme `AmateMac` on the runner's macOS (`AmateMacTests`, hosted by the Mac app signed to run locally) and builds the Mac app's Release configuration without signing. Its floor of tests run is `scripts/tests-floor-mac.txt`.

The job `desk` runs the tests of the upstream copy of desk (`cargo test --locked` in `upstream/qm-desk/`), builds its release binary with `scripts/build-desk.sh` (see [upstream.md](upstream.md#desk)), runs `xcodebuild test` for the scheme `AmateDesk` (`AmateDeskTests`, hosted by AMATE Desk signed to run locally; floor `scripts/tests-floor-desk.txt`), and builds AMATE Desk's Release configuration signed ad hoc and checks it with `scripts/check-desk-app.py`.

qm's own tests (`upstream/qm-ios/QMTests/`) are not built.

The requirement lists in `site/requirements/` are checked by `.github/workflows/requirements.yml`. See [`site/requirements/README.md`](../site/requirements/README.md).

## Translations

The English text is the key, as in AMATE's web app. Japanese goes in `Amate/Localizable.xcstrings` and `Amate/InfoPlist.xcstrings` (permission prompts). Add them with `scripts/add-strings.py <catalog> <additions.json>`, which keeps the layout of the file. The product is called AMATE on screen: a qm string that says "QM" gets an `en` value and a `ja` value that say AMATE instead.

`scripts/check-strings.py` (CI runs it) reads the keys from the Swift sources and fails when the number of translated upstream keys drops below `scripts/strings-floor.txt`, when a "QM" string has no AMATE values, when a Japanese value breaks AMATE's style (full-width brackets, no dash the English lacks, サーバ not サーバー), when placeholders differ from the key, or when a key of amate's own code (`Amate/` and `AmateMac/`) is also an upstream key. Raise the floor when you add translations. The check finds keys with regular expressions and does not know the type of an interpolation (`%@` or `%lld`), so a translation it counts may still not show; look at the screens in Japanese on a device to be sure. Text that qm builds as a `String` (most of its error messages, and strings put together from parts) stays English unless a patch routes it through the catalog with `Bundle.main.localizedString(forKey:value:table:)`, as `0002` to `0004` do (not `LocalizedStringKey(String)`, which reads Markdown). The check reads the literals passed to those lookups and to `String(localized:)`, and those the voice screen puts in its status line (`status =`, `closingStatus =`, `fail(`); a key that reaches a lookup only through a variable (an array of picker options, a `return` in a computed property) is listed as found in no source and is not counted toward the floor.

## Screens in Japanese

`AmateUITests` launches the app in Japanese, signed in to a fake workspace, and opens the app's main screens: the conversation list, a conversation, a new chat, search, the account menu, More and each screen under it. It never touches a real sign-in.

- `scripts/fake-qm-server.py` is the fake workspace (Python standard library only). CI starts it on port 8765 before `xcodebuild test`. It answers the portal API with made-up English data and logs every request; a path it does not know gets 404 and a `404 GET /path` line in the log.
- In Debug builds, `Amate/AmateApp.swift` saves a session for the workspace when launched with `-workspaceOrigin http://localhost:8765 -AmateUITestSession <token>`. Release builds leave that code out.
- A screen that does not open is written down and skipped, so the test fails only if the app crashes.
- CI uploads the artifact `ui-screens`: a screenshot (`.png`), the accessibility tree (`.txt`) and its labels (`.labels.txt`) for each screen, `summary.txt` (screens shown and missed), `fake-qm-server.log`, and `english.txt`, which counts per screen the labels still in English and those that say QM. A label is split into the parts VoiceOver and qm join (`、`, `, ` and ` · `) and counts when one part is English and not data, even if other parts are Japanese ("Notes, 未読, Needs attention" counts). Data is text the fake workspace returns (except a string that is also a key of the string catalog, such as the server's "Personal", which counts when it shows in English), a product or service name (AMATE, Slack, Gmail, GitHub and so on), a file size or an email address. The app's own label and single-word image labels (symbol and asset names) are left out.
- `scripts/check-ui-english.py` (the last step of CI) fails when a screen counts more than `scripts/ui-english-ceiling.txt` allows, when a label says QM (the ceiling is 0; a label that cannot be fixed would get a higher number with its reason as a comment), or when a screen is missing. When a change shows less English, it prints the lower numbers; write them into the ceiling file.

## The website

The website's source is in `site/` (English in `site/en/`, Japanese in `site/ja/`). It is built with Zensical, which reads `mkdocs.en.yml` and `mkdocs.ja.yml`:

```sh
python3 -m venv .venv
.venv/bin/pip install --only-binary :all: --require-hashes -r site/requirements.txt
PATH="$PWD/.venv/bin:$PATH" site/build.sh   # writes site/public/
```

The `Pages` workflow (`.github/workflows/pages.yml`) runs the same build with `--strict` on pull requests that change `site/`. A push to `main` also publishes it to GitHub Pages, which https://docs.amate.ai/apple/ serves. `SITE_URL` (a repository variable, default `https://docs.amate.ai/apple/`) sets only the canonical links and the sitemap.
