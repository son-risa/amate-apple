# Objects × operations × permissions: AMATE Desk の読んでよい app の一覧（AMATE Desk 自身）

## A-032 AMATE Desk の読んでよい app の一覧（AMATE Desk 自身） × 足す
- Page: https://docs.amate.ai/apple/requirements/#op-A-032
- Type: 更新. Operation: 足す. Original name: Add App…. Via: 本人
- Permissions: サインイン前の人 可 / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-053 (Apps AMATE May Read の窓（AMATE Desk 自身）), SC-054 (app を選ぶ画面と注意（AMATE Desk 自身）)
- Note: 同じ app をもう一度足すと、前の行を新しい在処で置き換える
- Promises: PRM-123 (RD-123)
- Requirement detail RD-123: AMATE Desk reads only an app on the person's list, and only while that app runs from its listed path with the bundle ID it has now. AMATE itself, AMATE Desk, Finder, Terminal, password managers and similar apps can never be listed. Browsers, Mail, Messages and similar apps are listed only after a warning. An app without a bundle ID cannot be listed. Without a settings file nothing is listed and nothing is paused.
- Entry 1: 部品の画面 `Apps AMATE May Read の Add App…（SC-053）`
  - 条件: app だけ選べる。決して載せない app は断り、ブラウザ・メール・メッセージなどは注意を出してから
  - 根拠: `AmateDesk/AppsView.swift:28`
- Entry 2: 部品の画面 `Add <app> Anyway の注意（SC-054）`
  - 条件: ブラウザ・メール・メッセージなどを足すとき
  - 根拠: `AmateDesk/AppsView.swift:44`

## A-033 AMATE Desk の読んでよい app の一覧（AMATE Desk 自身） × 外す
- Page: https://docs.amate.ai/apple/requirements/#op-A-033
- Type: 更新. Operation: 外す. Original name: Remove from List. Via: 本人
- Permissions: サインイン前の人 可 / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-053 (Apps AMATE May Read の窓（AMATE Desk 自身）)
- Note: 保存できなければ file を読み直し、The change could not be saved. を出す
- Promises: PRM-126 (RD-126)
- Requirement detail RD-126: A settings file that cannot be read or is damaged counts as paused with nothing listed. A damaged file is moved aside as .damaged before the next change, and a file that cannot be read for permission is left where it is and the change fails. A removal from the list that cannot be saved is undone in the window and the person is told that the change could not be saved.
- Entry 1: 部品の画面 `Apps AMATE May Read の Remove from List（SC-053）`
  - 根拠: `AmateDesk/AppsView.swift:22`
