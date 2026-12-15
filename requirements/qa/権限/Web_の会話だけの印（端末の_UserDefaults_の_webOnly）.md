# 物×処理×権限: Web の会話だけの印（端末の UserDefaults の webOnly）

## A-005 Web の会話だけの印（端末の UserDefaults の webOnly） × 更新
- 型: 更新。処理: （無し）。元の名: Web conversations only。経由: 尋ねた人
- 権限: サインイン前の人 口無し／サインインした利用者 可／仕組み 該当しない
- 画面: SC-003（会話一覧）、SC-046（設定）
- 約束: なし
- 入口 1: 部品の画面 `アカウントのメニューの Web conversations only（SC-007）`
  - 根拠: `upstream/qm-ios/QM/QMApp.swift:263`
- 入口 2: 部品の画面 `設定の Web conversations only（SC-046）`
  - 根拠: `upstream/qm-ios/QM/NativeSettings.swift:126`
- 入口 3: 部品の画面 `会話一覧が空のときの Show all conversations（SC-003）`
  - 条件: Web の会話だけを出していて、一覧が空のとき
  - 根拠: `upstream/qm-ios/QM/QMApp.swift:246`
