# Objects × operations × permissions: 下書き（端末の file・D-002）

## A-008 下書き（端末の file・D-002） × 更新
- Page: https://docs.amate.ai/apple/requirements/#op-A-008
- Type: 更新. Operation: (none). Original name: saveDraft. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-011 (会話（新しい会話も同じ画面）)
- Note: 会話ごとに 1 つの file。端末の backup から外し、端末が鍵をかけている間は読めない保護で書く。新しい会話（SC-014）も、送るまではこの下書きだけの会話
- Promises: PRM-72 (RD-72)
- Requirement detail RD-72: Drafts are saved per account with complete file protection, so they cannot be read while the device is locked, and their folder is left out of device backups. A draft that cannot be read is set aside, not overwritten.
- Entry 1: 部品の画面 `会話の入力欄（SC-011）`
  - 条件: 入力欄の文・添付・Model and effort の選びが変わるたび
  - 根拠: `upstream/qm-ios/QM/ChatView.swift:281`

## A-009 下書き（端末の file・D-002） × 一覧
- Page: https://docs.amate.ai/apple/requirements/#op-A-009
- Type: 一覧. Operation: (none). Original name: DraftStore.merging. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-003 (会話一覧)
- Note: 下書きの文の頭 80 字を会話の名にする
- Promises: PRM-138 (RD-138)
- Requirement detail RD-138: The conversation list shows the workspace's conversations together with the drafts on the device whose thread the workspace does not list, newest activity first, with a draft that has no activity yet at the top. A draft with no text, no pending message and no attachment is not listed, and a listed draft is titled with the first 80 characters of its text.
- Entry 1: 部品の画面 `会話一覧（SC-003）`
  - 条件: 文・送り待ち・添付のどれかを持ち、AMATE の一覧に無い下書きだけを、端末だけの会話として混ぜる
  - 根拠: `upstream/qm-ios/QM/AppModel.swift:271`

## A-010 下書き（端末の file・D-002） × 取得
- Page: https://docs.amate.ai/apple/requirements/#op-A-010
- Type: 取得. Operation: (none). Original name: drafts.read. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-011 (会話（新しい会話も同じ画面）)
- Note: 読めない下書きは消さずに名を変えて脇へ置く
- Promises: PRM-93 (RD-93)
- Requirement detail RD-93: When the agent ends its turn without a reply (finish_silently or stay_silent), the conversation shows neither the call nor its result, and the call is not counted with the tools it used. The other tools' rows stay as they are.
- Entry 1: 部品の画面 `会話を開く（SC-011）`
  - 根拠: `upstream/qm-ios/QM/QMApp.swift:312`
