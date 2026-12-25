# Objects × operations × permissions: AMATE Desk の一歩の記録（端末の file・D-005）

## A-028 AMATE Desk の一歩の記録（端末の file・D-005） × 開いて確かめる
- Page: https://docs.amate.ai/apple/requirements/#op-A-028
- Type: 更新. Operation: 開いて確かめる. Original name: DeskJournal(). Via: 直接
- Permissions: サインイン前の人 該当しない / サインインした利用者 該当しない / 仕組み 条件つき
- Note: 前の行の hash のつながりを確かめ、後の行が無いまま残った一歩に unknown の行を足す
- Promises: PRM-117 (RD-117)
- Requirement detail RD-117: Each journal line carries the hash of the line before it, the Mac's name and an ID for this launch. A journal whose last line is unfinished, unreadable or out of chain is not opened. At launch, a step with a before line but no after line gets an unknown line. Once the journal holds 1,000 lines, no further step is written or run.
- Entry 1: 内部のきっかけ `アプリの起動`
  - 条件: 起動のたび。開けなければ道具を出さず、メニューに理由を出す
  - 根拠: `AmateMac/MacAppDelegate.swift:51`
