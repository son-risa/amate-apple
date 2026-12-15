# 物×処理×権限: 見た目の選び（端末の UserDefaults の appearance）

## A-004 見た目の選び（端末の UserDefaults の appearance） × 更新
- 型: 更新。処理: （無し）。元の名: App appearance。経由: 尋ねた人
- 権限: サインイン前の人 口無し／サインインした利用者 可／仕組み 該当しない
- 画面: SC-046（設定）
- 注: アカウントのメニューは身元が取れてから出る。設定の画面（SC-046）にも同じ選びがある
- 約束: なし
- 入口 1: 部品の画面 `アカウントのメニューの App appearance（SC-006）`
  - 根拠: `upstream/qm-ios/QM/QMApp.swift:265`
- 入口 2: 部品の画面 `設定の Theme（SC-046）`
  - 根拠: `upstream/qm-ios/QM/NativeSettings.swift:119`
- 入口 3: 部品の画面 `設定の Use imported theme（SC-046）`
  - 条件: 取り込んだ配色（ST-009）があるとき
  - 根拠: `upstream/qm-ios/QM/NativeTheme.swift:149`
