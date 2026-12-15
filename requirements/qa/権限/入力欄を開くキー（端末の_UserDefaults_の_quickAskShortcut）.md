# 物×処理×権限: 入力欄を開くキー（端末の UserDefaults の quickAskShortcut）

## A-022 入力欄を開くキー（端末の UserDefaults の quickAskShortcut） × 変える
- 型: 更新。処理: 変える。元の名: Shortcut to Ask。経由: 尋ねた人
- 権限: サインイン前の人 口無し／サインインした利用者 可／仕組み 該当しない
- 画面: SC-048（メニューバーのメニューと入力欄のキーの選び（Mac の根））
- 注: キーは RegisterEventHotKey で登録するので、アクセシビリティと入力監視の許可を要しない（ST-014）
- 約束: PRM-88（RD-88）
- 要件詳細 RD-88: サインインしている間は、決めたキー（選ばなければ ⌥⌘A）で、どの app の前にも入力欄を出す。サインインしていないときは、入力欄の代わりに RD-87 の小さな窓を出す。このキーは、アクセシビリティと入力監視の許可を要しない
- 入口 1: 部品の画面 `メニューの Shortcut to Ask（SC-048）`
  - 条件: ⌥⌘A・⌃⌥⌘A・⌥Space から選ぶ
  - 根拠: `AmateMac/AmateMacApp.swift:69`
