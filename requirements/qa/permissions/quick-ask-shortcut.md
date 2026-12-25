# Objects × operations × permissions: 入力欄を開くキー（端末の UserDefaults の quickAskShortcut）

## A-022 入力欄を開くキー（端末の UserDefaults の quickAskShortcut） × 変える
- Page: https://docs.amate.ai/apple/requirements/#op-A-022
- Type: 更新. Operation: 変える. Original name: Shortcut to Ask. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-048 (メニューバーのメニューと入力欄のキーの選び（Mac の根）)
- Note: キーは RegisterEventHotKey で登録するので、アクセシビリティと入力監視の許可を要しない（ST-014）
- Promises: PRM-88 (RD-88), PRM-96 (RD-96)
- Requirement detail RD-88: While the person is signed in, a shortcut, Option-Command-A unless the person picks another, opens the request panel in front of any app. Signed out, it shows the small window of RD-87 instead. The shortcut needs no Accessibility or Input Monitoring permission.
- Requirement detail RD-96: When another app already holds the chosen shortcut, the menu says so, naming the keys and asking the person to choose another shortcut; any other registration error names the keys and the error number. Choosing a shortcut that registers clears the message.
- Entry 1: 部品の画面 `メニューの Shortcut to Ask（SC-048）`
  - 条件: ⌥⌘A・⌃⌥⌘A・⌥Space から選ぶ
  - 根拠: `AmateMac/AmateMacApp.swift:69`
