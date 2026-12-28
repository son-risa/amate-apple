# Screens: AMATE Desk のアプリ

## SC-052 AMATE Desk のメニューバーのメニュー（AMATE Desk 自身の根）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-052
- Kind: 画面. Parent: none (root)
- Operations: A-034 (AMATE Desk の読む状態（AMATE Desk 自身） / 止める), A-035 (AMATE Desk の読む状態（AMATE Desk 自身） / 戻す), A-036 (AMATE Desk の状態（AMATE Desk 自身） / 答える), A-037 (AMATE Desk の許し（AMATE Desk 自身） / 頼む・背景を許す)
- Source: `AmateDesk/AmateDeskApp.swift:9`
- Promises: PRM-129 (RD-129)
- Requirement detail RD-129: AMATE Desk is ready only when the link version matches, Accessibility and Screen Recording are allowed and it is allowed to run in the background, which needs it to be in an Applications folder. Its menu says in words whether each is allowed, shows only the background line when the permissions could not be read, and shows the hint to ask for permissions only when one is missing.

## SC-053 Apps AMATE May Read の窓（AMATE Desk 自身）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-053
- Kind: 画面. Parent: SC-052 (AMATE Desk のメニューバーのメニュー（AMATE Desk 自身の根）)
- Shown when: メニューの Apps AMATE May Read… を使ったとき
- Operations: A-032 (AMATE Desk の読んでよい app の一覧（AMATE Desk 自身） / 足す), A-033 (AMATE Desk の読んでよい app の一覧（AMATE Desk 自身） / 外す), A-035 (AMATE Desk の読む状態（AMATE Desk 自身） / 戻す)
- Source: `AmateDesk/AppsView.swift:6`
- Promises: PRM-123 (RD-123)
- Requirement detail RD-123: AMATE Desk reads only an app on the person's list, and only while that app runs from its listed path with the bundle ID it has now. AMATE itself, AMATE Desk, Finder, Terminal, password managers and similar apps can never be listed. Browsers, Mail, Messages and similar apps are listed only after a warning. An app without a bundle ID cannot be listed. Without a settings file nothing is listed and nothing is paused.

## SC-054 app を選ぶ画面と注意（AMATE Desk 自身）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-054
- Kind: 画面. Parent: SC-053 (Apps AMATE May Read の窓（AMATE Desk 自身）)
- Shown when: Add App… を使ったとき。ブラウザ・メール・メッセージなどは注意が付く
- Operations: A-032 (AMATE Desk の読んでよい app の一覧（AMATE Desk 自身） / 足す)
- Source: `AmateDesk/AppsView.swift:54`
- Promises: PRM-123 (RD-123)
- Requirement detail RD-123: AMATE Desk reads only an app on the person's list, and only while that app runs from its listed path with the bundle ID it has now. AMATE itself, AMATE Desk, Finder, Terminal, password managers and similar apps can never be listed. Browsers, Mail, Messages and similar apps are listed only after a warning. An app without a bundle ID cannot be listed. Without a settings file nothing is listed and nothing is paused.

## SC-055 AMATE が読んでいる間の窓（AMATE Desk 自身）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-055
- Kind: 画面. Parent: none (root)
- Shown when: 一歩が動いている間（画面の写しには入らない）
- Operations: A-034 (AMATE Desk の読む状態（AMATE Desk 自身） / 止める)
- Source: `AmateDesk/DeskIndicator.swift:9`
- Promises: PRM-125 (RD-125)
- Requirement detail RD-125: While AMATE Desk reads an app, a small window in the top right corner says AMATE is reading that app and offers Stop Reading; it goes away when the step ends. It has no setting to hide it and is left out of screen pictures.
