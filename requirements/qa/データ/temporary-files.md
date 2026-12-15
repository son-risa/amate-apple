# データモデル: D-004 temporary-files

- 種類: 端末の持ち物（file）。欄の数: 0。主キー: 無し
- 形: `temporary-files: OS の一時の dir。録音（qm-dictation-<uuid>.m4a）・file の preview の写し・上げる途中の写し。使い終わると消す`
- 読み書きする操作（確か）: A-017（録音（端末の一時 file・D-004） / 録る）、A-018（file の写し（端末の一時 file・D-004） / 見る）
- 約束: PRM-74（RD-74）
- 要件詳細 RD-74: 音声入力の録音と、preview で開いた file の写しは、完全な file の保護を付けた一時 file にする。録音は文字にし終えたか取り消したときに、preview の写しは preview を閉じたときに消す
