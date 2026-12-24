# Objects × operations × permissions: file の写し（端末の一時 file・D-004）

## A-018 file の写し（端末の一時 file・D-004） × 見る
- Page: https://docs.amate.ai/apple/requirements/#op-A-018
- Type: 追加. Operation: 見る. Original name: File preview. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-011 (会話（新しい会話も同じ画面）), SC-038 (Files)
- External systems: X-01 (AMATE portal)
- Note: AMATE から file を落として（/api/files/:id/content）一時 file にし、OS の preview で開く。閉じると消す
- Promises: PRM-74 (RD-74)
- Requirement detail RD-74: Dictation recordings and copies of files opened for preview are temporary files with complete file protection. A recording is deleted once it has been turned into text or is cancelled, and a preview copy is deleted when the preview closes.
- Entry 1: 部品の画面 `会話の添付を押す（SC-011）`
  - 根拠: `upstream/qm-ios/QM/ChatView.swift:729`
- Entry 2: 部品の画面 `Files の行を押す（SC-038）`
  - 根拠: `upstream/qm-ios/QM/NativeFiles.swift:247`
