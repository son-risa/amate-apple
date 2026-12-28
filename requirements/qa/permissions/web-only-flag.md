# Objects × operations × permissions: Web の会話だけの印（端末の UserDefaults の webOnly）

## A-005 Web の会話だけの印（端末の UserDefaults の webOnly） × 更新
- Page: https://docs.amate.ai/apple/requirements/#op-A-005
- Type: 更新. Operation: (none). Original name: Web conversations only. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-003 (会話一覧), SC-046 (設定)
- Promises: PRM-133 (RD-133)
- Requirement detail RD-133: With Web only on, the conversation list shows only Web conversations and the list request carries surface=web. With it off, all conversations show and the request carries no surface.
- Entry 1: 部品の画面 `アカウントのメニューの Web conversations only（SC-007）`
  - 根拠: `upstream/qm-ios/QM/QMApp.swift:281`
- Entry 2: 部品の画面 `設定の Web conversations only（SC-046）`
  - 根拠: `upstream/qm-ios/QM/NativeSettings.swift:126`
- Entry 3: 部品の画面 `会話一覧が空のときの Show all conversations（SC-003）`
  - 条件: Web の会話だけを出していて、一覧が空のとき
  - 根拠: `upstream/qm-ios/QM/QMApp.swift:264`
