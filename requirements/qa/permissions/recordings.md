# Objects × operations × permissions: 録音（端末の一時 file・D-004）

## A-017 録音（端末の一時 file・D-004） × 録る
- Page: https://docs.amate.ai/apple/requirements/#op-A-017
- Type: 追加. Operation: 録る. Original name: Dictation. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-011 (会話（新しい会話も同じ画面）)
- External systems: X-01 (AMATE portal)
- Note: 録った音を AMATE に送り（/api/dictation）、返った文を入力欄に入れる。終わったら一時 file を消す
- Promises: PRM-74 (RD-74)
- Requirement detail RD-74: Dictation recordings and copies of files opened for preview are temporary files with complete file protection. A recording is deleted once it has been turned into text or is cancelled, and a preview copy is deleted when the preview closes.
- Entry 1: 部品の画面 `会話の入力欄のマイク（SC-011）`
  - 条件: マイクの許可（ST-012）があるとき
  - 根拠: `upstream/qm-ios/QM/ChatView.swift:928`
  - Settings that apply: ST-012 (OS の許可:マイク)
