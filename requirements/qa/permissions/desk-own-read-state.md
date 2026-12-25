# Objects × operations × permissions: AMATE Desk の読む状態（AMATE Desk 自身）

## A-034 AMATE Desk の読む状態（AMATE Desk 自身） × 止める
- Page: https://docs.amate.ai/apple/requirements/#op-A-034
- Type: 更新. Operation: 止める. Original name: Stop Reading. Via: 本人
- Permissions: サインイン前の人 可 / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-052 (AMATE Desk のメニューバーのメニュー（AMATE Desk 自身の根）), SC-055 (AMATE が読んでいる間の窓（AMATE Desk 自身）)
- Note: ⌃⌥⌘. でも止まる。止めた印は、file に書けなくてもこの起動の間は保つ
- Promises: PRM-124 (RD-124), PRM-126 (RD-126)
- Requirement detail RD-124: Control-Option-Command-period, the Stop Reading button of the indicator and the Stop Reading item of the Desk menu all end the running step and pause AMATE Desk. The pause holds in memory even when it cannot be saved, and a stop neither waits for the settings file's lock nor overwrites another writer's change. The pause ends only from the AMATE Desk window or menu, and a stop that comes during a resume keeps the pause. The stop key needs no Accessibility or Input Monitoring; if it cannot be set, the menu does not show it.
- Requirement detail RD-126: A settings file that cannot be read or is damaged counts as paused with nothing listed. A damaged file is moved aside as .damaged before the next change, and a file that cannot be read for permission is left where it is and the change fails. A removal from the list that cannot be saved is undone in the window and the person is told that the change could not be saved.
- Entry 1: 部品の画面 `読んでいる間の窓の Stop Reading（SC-055）`
  - 条件: 一歩が動いている間だけ。隠す設定は無い
  - 根拠: `AmateDesk/DeskIndicator.swift:55`
- Entry 2: 部品の画面 `メニューの Stop Reading（SC-052）`
  - 条件: 一歩が動いている間だけ。キーを置けなければ、キーの表示は付かない
  - 根拠: `AmateDesk/AmateDeskApp.swift:119`

## A-035 AMATE Desk の読む状態（AMATE Desk 自身） × 戻す
- Page: https://docs.amate.ai/apple/requirements/#op-A-035
- Type: 更新. Operation: 戻す. Original name: Resume. Via: 本人
- Permissions: サインイン前の人 可 / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-052 (AMATE Desk のメニューバーのメニュー（AMATE Desk 自身の根）), SC-053 (Apps AMATE May Read の窓（AMATE Desk 自身）)
- Note: 戻せるのは AMATE Desk 自身の窓とメニューだけ。AMATE の側からは戻せない
- Promises: PRM-124 (RD-124)
- Requirement detail RD-124: Control-Option-Command-period, the Stop Reading button of the indicator and the Stop Reading item of the Desk menu all end the running step and pause AMATE Desk. The pause holds in memory even when it cannot be saved, and a stop neither waits for the settings file's lock nor overwrites another writer's change. The pause ends only from the AMATE Desk window or menu, and a stop that comes during a resume keeps the pause. The stop key needs no Accessibility or Input Monitoring; if it cannot be set, the menu does not show it.
- Entry 1: 部品の画面 `Apps AMATE May Read の Resume（SC-053）`
  - 条件: 止めた後だけ
  - 根拠: `AmateDesk/AppsView.swift:31`
- Entry 2: 部品の画面 `メニューの Resume（SC-052）`
  - 条件: 止めた後だけ
  - 根拠: `AmateDesk/AmateDeskApp.swift:126`
