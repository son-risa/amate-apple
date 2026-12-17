# Upstream and patches

## The upstream copy

`upstream/qm-ios/` is an unmodified copy of the `ios/` directory of [yc-software/qm](https://github.com/yc-software/qm), first added with `git subtree` and updated by `scripts/pull-upstream.sh`. The app target does not build it directly: `scripts/prepare-qm.sh` (run by XcodeGen before it generates the project) copies `upstream/qm-ios/QM/` to `Generated/qm/QM/` and applies `patches/qm-ios/*.patch`; the app builds that copy, except `Info.plist`. Its tests (`QMTests/`) are not built. Files copied from it into the app name their upstream path and commit at the top.

The license of the copied code is in `upstream/LICENSE-qm`.

## Patches

`patches/qm-ios/*.patch` are small changes to the upstream copy, applied in order:

- `0001` removes `@main` from `QMApp.swift` and qm's `QMAppDelegate` (the app's `AppDelegate` takes over its work).
- `0002` makes qm's shared parts that take a `String` (the action button label, page heading, loading label and a few others, and `QMError.message`) look their text up in the string catalog.
- `0003` does the same for the screens' shared copy that qm passes as a `String` (the bottom bar, the tiles and section titles of More, the conversation list's sections and row labels, the message field's placeholder, picker options, connection rows, and the voice screen).
- `0004` does the same for the captions of the list rows of More (the inbox's state and priority, a file's kind, a scheduled task's interval, whether a webhook is on, an app's status and access) and the inbox's priority picker, as well as a webhook's signing-secret guidance and the default inbox source name "Email" (other source names are shown as they are).
- `0005` makes the app's sign-in open a private browser session, so signing in again after signing out asks for a passkey instead of reusing the browser's IdP session (connecting accounts such as Gmail keeps the shared session).
- `0006` names the voice call AMATE in the system call screen.
- `0007` adds a line under the message field's dictation saying that the recording goes to OpenAI, as qm's voice screen already does.
- `0008` stops showing a bare error code from the server (such as `not_found`): a 404 `not_found` says the item is no longer available, the other codes fall back to the status's sentence, and a conversation that answers 404 offers the conversation list instead of a retry.
- `0009` sends `Accept-Language` with every request to AMATE, in the language the app itself runs in (Japanese or English), so the server can word its error messages in it.
- `0010` puts `#if os(iOS)` around the parts of three files that the Mac app does not build: `storeFile`, `upload` and `stream` in `APIClient.swift`, everything in `Models.swift` but `QMError`, and the iOS window lookup in `WebAuthentication.swift` (the Mac app uses its key window). It only adds lines, so iOS builds the same code as before. It ends at the last line of `Models.swift`, so a change there in upstream stops it from applying.
- `0011` puts the session in the data protection keychain on macOS, as on iOS, unless the build sets `AMATE_FILE_KEYCHAIN` (CI's ad-hoc test build; see [development.md](development.md)). It turns the keychain query into a variable and adds the macOS lines after it; the lines that name the service and account stay as they are.
- `0012` adds the keychain's status to the two messages `SessionVault.write` throws when it cannot save or update the session, such as "Could not securely update your session. (OSStatus -34018)". The sentence is still looked up in the string catalog; the status is appended after it. It also removes and re-adds, unchanged, the line that sets `kSecAttrAccessible` to `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`: the mutation test for PRM-66 changes that line inside the patch, and it could not if the line were context, since the patches apply with no fuzz. Keep the pair when writing the patch again.
- `0013` leaves the calls to `finish_silently` and `stay_silent` and their results out of the conversation, as AMATE's web does (REQ-189). These are the tools the agent calls to end its turn without a reply; their rows only show the agent's own note and a fixed result. They are dropped in `NativeWorkItem.supports`, so they are not counted with the tools it used either. Whether a turn ended silently is still read from the result, as before.
- `0014` looks up the copy that qm still built as a plain `String` on a context's page (the conversation count and workspace kind under the title, the Files, Apps, Skills and Model buttons, the On, Off and Default choices, and the bot policy labels), the "Release to send" and "Release to cancel" hints while dictating, and the conversation list's spoken labels (unread mentions, a section's heading with its members and the avatar stack of those members, Expanded and Collapsed, Show more and Show less). The avatar stack is looked up as `with %@` in lower case, so that its Japanese matches the section heading's "参加者"; `With %@` belongs to a loop item grouped with another.

A patch that no longer applies stops the build.

## Updating upstream

`scripts/pull-upstream.sh` replaces `upstream/qm-ios/` with the `ios/` tree of the latest upstream `main` and commits it. Only file contents are copied; upstream commit messages are not read.

To take a given upstream commit instead of `main`, pass its full 40-character id: `scripts/pull-upstream.sh <commit id>`. Use this to keep the app at the same upstream commit as the server it talks to.

The upstream copy is shipped code: it runs as the app itself and reads its keychain. Update it on a branch and review the diff before merging, as for any other change.

After committing, `scripts/pull-upstream.sh` applies the patches and runs the string check. When a patch no longer applies, edit the upstream file in a scratch copy and write the patch again with `diff -u a/QM/<file> b/QM/<file>`.

## desk

`upstream/qm-desk/` is an unmodified copy of the `desktop/desk` directory of the same repository: a small Rust program that reads a Mac app's accessibility tree and takes pictures of its windows, speaking JSON lines on stdio (see its `README.md` and `PROTOCOL.md`). A separate Mac app, AMATE Desk, will ship it and start it; that app is not in the repository yet. Nothing in it is patched.

- `scripts/pull-upstream-desk.sh` replaces the copy with the `desktop/desk` tree of the latest upstream `main` and commits it, the same way as `scripts/pull-upstream.sh` does for `upstream/qm-ios/`. The two copies may come from different upstream commits.
- `scripts/build-desk.sh` builds it for Apple silicon with `cargo build --release --locked` and puts the binary at `Generated/desk/desk`. Cargo writes to `Generated/desk/target`, so the copy itself is never changed. Building it needs CMake, for the whisper.cpp library one of its crates builds.
- Its license is MIT, the same as `upstream/LICENSE-qm`.
- Review an update's diff as for the iOS copy: AMATE Desk will run it with the Accessibility and Screen Recording permissions.
