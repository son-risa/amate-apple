# Screens: Mac のアプリ

## SC-048 メニューバーのメニューと入力欄のキーの選び（Mac の根）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-048
- Kind: 画面. Parent: none (root)
- Operations: A-020 (Mac の portal の session（端末の Keychain の項目） / サインインする), A-021 (Mac の portal の session（端末の Keychain の項目） / サインアウトする), A-022 (入力欄を開くキー（端末の UserDefaults の quickAskShortcut） / 変える)
- Source: `AmateMac/AmateMacApp.swift:8`
- Promises: PRM-86 (RD-86)
- Requirement detail RD-86: On Mac, the app lives in the menu bar and has no Dock icon. Its menu shows the signed-in name and lets the person open the request panel, sign out and quit.

## SC-049 開き直しの窓
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-049
- Kind: 画面. Parent: SC-048 (メニューバーのメニューと入力欄のキーの選び（Mac の根）)
- Shown when: 動いているアプリを開き直したとき, 保存した session なしで起動したとき
- Operations: A-020 (Mac の portal の session（端末の Keychain の項目） / サインインする)
- Source: `AmateMac/WelcomeView.swift:42`
- Promises: PRM-87 (RD-87)
- Requirement detail RD-87: When the app is opened again while it runs, or starts without a saved session, it shows a small window, because the menu bar icon can be out of sight.

## SC-050 一言で頼む入力欄
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-050
- Kind: 画面. Parent: SC-048 (メニューバーのメニューと入力欄のキーの選び（Mac の根）)
- Shown when: サインインしているときに、決めたキーかメニューの Ask AMATE… を使ったとき
- Operations: A-023 (クリップボードの画像・引き込んだ画像（添付） / 添付にする), A-024 (ほかの app で選んだ文字（サービスの Ask AMATE） / 受け取る), A-025 (クリップボードの文字（答え・答えの表） / 答えを写す), A-026 (画面の写し（本人が選んだ窓か画面） / 撮る)
- Source: `AmateMac/QuickAskView.swift:5`
- Promises: PRM-88 (RD-88), PRM-89 (RD-89)
- Requirement detail RD-88: While the person is signed in, a shortcut, Option-Command-A unless the person picks another, opens the request panel in front of any app. Signed out, it shows the small window of RD-87 instead. The shortcut needs no Accessibility or Input Monitoring permission.
- Requirement detail RD-89: Each time the panel opens it starts a new conversation; what is typed while it stays open continues that conversation.

## SC-051 画面を選ぶ OS の窓
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-051
- Kind: 画面. Parent: SC-050 (一言で頼む入力欄)
- Shown when: 入力欄の窓のボタンを押したとき。見せたい窓だけを本人が選ぶ
- Operations: A-026 (画面の写し（本人が選んだ窓か画面） / 撮る)
- Source: `AmateMac/ScreenPicker.swift:7`
- Promises: PRM-92 (RD-92)
- Requirement detail RD-92: A screen picture is taken only of the window or display the person chooses in the system's picker. The app does not list or read other windows itself.
