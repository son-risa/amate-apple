# Data model: D-005 desk-journal
- Page: https://docs.amate.ai/apple/requirements/#dm-D-005

- Kind: 端末の持ち物（file）. Columns: 0. Primary key: (none)
- Shape: `desk-journal: Application Support の AMATE Desk Journal/steps.jsonl。一歩ごとの before・after・unknown の行（JSON Lines）。各行は前の行の hash・Mac の名・起動ごとの窓の id を持つ。1,000 行まで。木と画面の写しは書かない`
- Operations that read or write it (sure): A-027 (ほかの app の画面（AMATE Desk の一覧に載せた app・同じ Mac） / 読む), A-028 (AMATE Desk の一歩の記録（端末の file・D-005） / 開いて確かめる)
- Promises: none
