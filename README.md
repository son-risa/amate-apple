# amate for Apple platforms

amate is an iPhone app for approving sign-in requests from [rust-idp](https://github.com/son-risa/rust-idp).
When a service asks rust-idp to sign you in through CIBA, amate shows the request and lets you approve it with a passkey or reject it.

The first version only approves. More screens come later, and a macOS target will join this repository.

## Layout

| Path | What it is |
|---|---|
| `upstream/qm-ios/` | An unmodified copy of the `ios/` directory of [yc-software/qm](https://github.com/yc-software/qm), first added with `git subtree` and updated by `scripts/pull-upstream.sh`. It is not built. Files later copied from it into the app will name their upstream path and commit at the top. |
| `upstream/LICENSE-qm` | The MIT license of yc-software/qm. |
| `scripts/pull-upstream.sh` | Replaces `upstream/qm-ios/` with the `ios/` tree of the latest upstream `main` and commits it. Only file contents are copied; upstream commit messages are not read. |

## License

MIT (see `LICENSE`). Code copied from yc-software/qm stays under its MIT license (see `upstream/LICENSE-qm`).
