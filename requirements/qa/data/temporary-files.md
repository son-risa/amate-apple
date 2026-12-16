# Data model: D-004 temporary-files
- Page: https://docs.amate.ai/apple/requirements/#dm-D-004

- Kind: 端末の持ち物（file）. Columns: 0. Primary key: (none)
- Shape: `temporary-files: OS の一時の dir。録音（qm-dictation-<uuid>.m4a）・file の preview の写し・上げる途中の写し。使い終わると消す`
- Operations that read or write it (sure): A-017 (録音（端末の一時 file・D-004） / 録る), A-018 (file の写し（端末の一時 file・D-004） / 見る)
- Promises: PRM-74 (RD-74)
- Requirement detail RD-74: Dictation recordings and copies of files opened for preview are temporary files with complete file protection. A recording is deleted once it has been turned into text or is cancelled, and a preview copy is deleted when the preview closes.
