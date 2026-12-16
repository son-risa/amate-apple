# Screens: iPhone のアプリ

## SC-001 根（会話一覧と右の面を引き出しで持つ）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-001
- Kind: 画面. Parent: none (root)
- Source: `upstream/qm-ios/QM/QMApp.swift:16`
- Promises: none

## SC-002 サインインの画面
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-002
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Shown when: portal の session が無い
- Operations: A-001 (portal の session（端末の Keychain の項目） / サインインする)
- Source: `upstream/qm-ios/QM/Theme.swift:162`
- Promises: none

## SC-003 会話一覧
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-003
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Shown when: 身元が取れた
- Operations: A-005 (Web の会話だけの印（端末の UserDefaults の webOnly） / 更新), A-009 (下書き（端末の file・D-002） / 一覧)
- Source: `upstream/qm-ios/QM/QMApp.swift:45`
- Promises: none

## SC-004 アカウントのメニュー: workspace を変える
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-004
- Kind: メニュー. Parent: SC-003 (会話一覧)
- Destination: 移る SC-008 (upstream/qm-ios/QM/QMApp.swift:264)
- Promises: none

## SC-005 アカウントのメニュー: サインアウト
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-005
- Kind: メニュー. Parent: SC-003 (会話一覧)
- Destination: 操作 A-002 (upstream/qm-ios/QM/QMApp.swift:273)
- Promises: none

## SC-006 アカウントのメニュー: 見た目
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-006
- Kind: メニュー. Parent: SC-003 (会話一覧)
- Destination: 操作 A-004 (upstream/qm-ios/QM/QMApp.swift:265)
- Promises: none

## SC-007 アカウントのメニュー: Web の会話だけ
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-007
- Kind: メニュー. Parent: SC-003 (会話一覧)
- Destination: 操作 A-005 (upstream/qm-ios/QM/QMApp.swift:263)
- Promises: none

## SC-008 workspace を変える画面
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-008
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Operations: A-003 (workspace の origin（端末の UserDefaults の workspaceOrigin） / workspace を変える)
- Source: `upstream/qm-ios/QM/WorkspacePicker.swift:3`
- Promises: none

## SC-009 workspace に接続できない表示
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-009
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Shown when: portal の session があるのに身元が取れない
- Source: `upstream/qm-ios/QM/QMApp.swift:206`
- Promises: none

## SC-010 接続できない表示: workspace を変える
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-010
- Kind: メニュー. Parent: SC-009 (workspace に接続できない表示)
- Destination: 移る SC-008 (upstream/qm-ios/QM/QMApp.swift:215)
- Promises: none

## SC-011 会話（新しい会話も同じ画面）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-011
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Operations: A-008 (下書き（端末の file・D-002） / 更新), A-010 (下書き（端末の file・D-002） / 取得), A-011 (添付（端末の file・D-003） / 追加), A-015 (モデルの選び（端末の UserDefaults の model-picks:<origin>） / 更新), A-017 (録音（端末の一時 file・D-004） / 録る), A-018 (file の写し（端末の一時 file・D-004） / 見る)
- Source: `upstream/qm-ios/QM/ChatView.swift:4`
- Promises: PRM-83 (RD-83), PRM-93 (RD-93)
- Requirement detail RD-83: Opening a conversation AMATE no longer has (404 not_found) shows a notice in the person's language that it is no longer available, without AMATE's bare code and without a retry button, and a button takes the person back to the conversation list.
- Requirement detail RD-93: When the agent ends its turn without a reply (finish_silently or stay_silent), the conversation shows neither the call nor its result, and the call is not counted with the tools it used. The other tools' rows stay as they are.

## SC-012 会話が 404 のとき: 会話の一覧に戻る
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-012
- Kind: メニュー. Parent: SC-011 (会話（新しい会話も同じ画面）)
- Destination: 移る SC-003 (patches/qm-ios/0008-not-found-notice.patch:90)
- Promises: PRM-83 (RD-83)
- Requirement detail RD-83: Opening a conversation AMATE no longer has (404 not_found) shows a notice in the person's language that it is no longer available, without AMATE's bare code and without a retry button, and a button takes the person back to the conversation list.

## SC-013 下の帯: 会話一覧
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-013
- Kind: メニュー. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Destination: 移る SC-003 (upstream/qm-ios/QM/ShellNav.swift:57)
- Promises: none

## SC-014 下の帯: 新しい会話
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-014
- Kind: メニュー. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Destination: 移る SC-011 (upstream/qm-ios/QM/ShellNav.swift:58)
- Promises: none

## SC-015 下の帯: Talk to QM
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-015
- Kind: メニュー. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Destination: 移る SC-047 (upstream/qm-ios/QM/ShellNav.swift:60)
- Promises: none

## SC-016 下の帯: More
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-016
- Kind: メニュー. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Destination: 移る SC-017 (upstream/qm-ios/QM/ShellNav.swift:63)
- Promises: none

## SC-017 More（workspace のタイル）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-017
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Source: `upstream/qm-ios/QM/WorkspaceView.swift:86`
- Promises: none

## SC-018 検索
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-018
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Source: `upstream/qm-ios/QM/SearchView.swift:174`
- Promises: none

## SC-019 会話一覧の札: 検索
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-019
- Kind: メニュー. Parent: SC-003 (会話一覧)
- Destination: 移る SC-018 (upstream/qm-ios/QM/QMApp.swift:323)
- Promises: none

## SC-020 アカウントのメニュー: アーカイブした会話
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-020
- Kind: メニュー. Parent: SC-003 (会話一覧)
- Destination: 移る SC-021 (upstream/qm-ios/QM/QMApp.swift:262)
- Promises: none

## SC-021 アーカイブした会話
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-021
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Source: `upstream/qm-ios/QM/QMApp.swift:355`
- Promises: none

## SC-022 More のタイル: 受信箱
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-022
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-035 (upstream/qm-ios/QM/WorkspaceView.swift:76)
- Promises: none

## SC-023 More のタイル: カレンダー（近日の表示だけ）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-023
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-036 (upstream/qm-ios/QM/WorkspaceView.swift:69)
- Promises: none

## SC-024 More のタイル: Contexts
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-024
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-037 (upstream/qm-ios/QM/WorkspaceView.swift:63)
- Promises: none

## SC-025 More のタイル: Files
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-025
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-038 (upstream/qm-ios/QM/WorkspaceView.swift:64)
- Promises: none

## SC-026 More のタイル: Crons
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-026
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-039 (upstream/qm-ios/QM/WorkspaceView.swift:65)
- Promises: none

## SC-027 More のタイル: Webhooks
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-027
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-040 (upstream/qm-ios/QM/WorkspaceView.swift:66)
- Promises: none

## SC-028 More のタイル: Loops
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-028
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-041 (upstream/qm-ios/QM/WorkspaceView.swift:75)
- Promises: none

## SC-029 More のタイル: Keychain（AMATE の接続と資格情報）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-029
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-042 (upstream/qm-ios/QM/WorkspaceView.swift:73)
- Promises: none

## SC-030 More のタイル: Apps
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-030
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-043 (upstream/qm-ios/QM/WorkspaceView.swift:68)
- Promises: none

## SC-031 More のタイル: Memory
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-031
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-044 (upstream/qm-ios/QM/WorkspaceView.swift:77)
- Promises: none

## SC-032 More のタイル: Skills
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-032
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-045 (upstream/qm-ios/QM/WorkspaceView.swift:67)
- Promises: none

## SC-033 More のタイル: 設定
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-033
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-046 (upstream/qm-ios/QM/WorkspaceView.swift:74)
- Promises: none

## SC-034 More のタイル: Talk to QM
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-034
- Kind: メニュー. Parent: SC-017 (More（workspace のタイル）)
- Destination: 移る SC-047 (upstream/qm-ios/QM/WorkspaceView.swift:78)
- Promises: none

## SC-035 受信箱
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-035
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Shown when: 身元の permissions に inbox がある
- Source: `upstream/qm-ios/QM/NativeInbox.swift:255`
- Promises: none

## SC-036 カレンダー（近日の表示だけ）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-036
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Shown when: 身元の permissions に inbox がある
- Source: `upstream/qm-ios/QM/WorkspaceView.swift:70`
- Promises: none

## SC-037 Contexts
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-037
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Source: `upstream/qm-ios/QM/NativeContexts.swift:95`
- Promises: none

## SC-038 Files
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-038
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Operations: A-018 (file の写し（端末の一時 file・D-004） / 見る)
- Source: `upstream/qm-ios/QM/NativeFiles.swift:273`
- Promises: none

## SC-039 Crons
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-039
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Source: `upstream/qm-ios/QM/NativeCrons.swift:122`
- Promises: none

## SC-040 Webhooks
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-040
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Source: `upstream/qm-ios/QM/NativeWebhooks.swift:134`
- Promises: none

## SC-041 Loops
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-041
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Shown when: 身元の permissions に loops がある
- Source: `upstream/qm-ios/QM/NativeLoops.swift:264`
- Promises: none

## SC-042 Keychain（AMATE の接続と資格情報）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-042
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Source: `upstream/qm-ios/QM/NativeKeychain.swift:145`
- Promises: none

## SC-043 Apps
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-043
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Source: `upstream/qm-ios/QM/NativeApps.swift:53`
- Promises: none

## SC-044 Memory
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-044
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Source: `upstream/qm-ios/QM/NativeMemory.swift:69`
- Promises: none

## SC-045 Skills
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-045
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Source: `upstream/qm-ios/QM/NativeSkills.swift:97`
- Promises: none

## SC-046 設定
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-046
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Operations: A-004 (見た目の選び（端末の UserDefaults の appearance） / 更新), A-005 (Web の会話だけの印（端末の UserDefaults の webOnly） / 更新), A-013 (取り込んだ配色（端末の UserDefaults の importedTheme） / 取り込む), A-014 (取り込んだ配色（端末の UserDefaults の importedTheme） / 削除)
- Source: `upstream/qm-ios/QM/NativeSettings.swift:107`
- Promises: none

## SC-047 Talk to QM（声の通話）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-047
- Kind: 画面. Parent: SC-001 (根（会話一覧と右の面を引き出しで持つ）)
- Operations: A-019 (声の通話（端末の OS の通話） / 話す)
- Source: `upstream/qm-ios/QM/NativeVoice.swift:829`
- Promises: none
