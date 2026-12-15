# 画面: iPhone のアプリ

## SC-001 根（会話一覧と右の面を引き出しで持つ）
- 種類: 画面。親: 無し（根）
- 根拠: `upstream/qm-ios/QM/QMApp.swift:16`
- 約束: なし

## SC-002 サインインの画面
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 出るとき: portal の session が無い
- できる操作: A-001（portal の session（端末の Keychain の項目） / サインインする）
- 根拠: `upstream/qm-ios/QM/Theme.swift:162`
- 約束: なし

## SC-003 会話一覧
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 出るとき: 身元が取れた
- できる操作: A-005（Web の会話だけの印（端末の UserDefaults の webOnly） / 更新）、A-009（下書き（端末の file・D-002） / 一覧）
- 根拠: `upstream/qm-ios/QM/QMApp.swift:45`
- 約束: なし

## SC-004 アカウントのメニュー: workspace を変える
- 種類: メニュー。親: SC-003（会話一覧）
- 行き先: 移る SC-008（upstream/qm-ios/QM/QMApp.swift:264）
- 約束: なし

## SC-005 アカウントのメニュー: サインアウト
- 種類: メニュー。親: SC-003（会話一覧）
- 行き先: 操作 A-002（upstream/qm-ios/QM/QMApp.swift:273）
- 約束: なし

## SC-006 アカウントのメニュー: 見た目
- 種類: メニュー。親: SC-003（会話一覧）
- 行き先: 操作 A-004（upstream/qm-ios/QM/QMApp.swift:265）
- 約束: なし

## SC-007 アカウントのメニュー: Web の会話だけ
- 種類: メニュー。親: SC-003（会話一覧）
- 行き先: 操作 A-005（upstream/qm-ios/QM/QMApp.swift:263）
- 約束: なし

## SC-008 workspace を変える画面
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- できる操作: A-003（workspace の origin（端末の UserDefaults の workspaceOrigin） / workspace を変える）
- 根拠: `upstream/qm-ios/QM/WorkspacePicker.swift:3`
- 約束: なし

## SC-009 workspace に接続できない表示
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 出るとき: portal の session があるのに身元が取れない
- 根拠: `upstream/qm-ios/QM/QMApp.swift:206`
- 約束: なし

## SC-010 接続できない表示: workspace を変える
- 種類: メニュー。親: SC-009（workspace に接続できない表示）
- 行き先: 移る SC-008（upstream/qm-ios/QM/QMApp.swift:215）
- 約束: なし

## SC-011 会話（新しい会話も同じ画面）
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- できる操作: A-008（下書き（端末の file・D-002） / 更新）、A-010（下書き（端末の file・D-002） / 取得）、A-011（添付（端末の file・D-003） / 追加）、A-015（モデルの選び（端末の UserDefaults の model-picks:<origin>） / 更新）、A-017（録音（端末の一時 file・D-004） / 録る）、A-018（file の写し（端末の一時 file・D-004） / 見る）
- 根拠: `upstream/qm-ios/QM/ChatView.swift:4`
- 約束: PRM-83（RD-83）、PRM-93（RD-93）
- 要件詳細 RD-83: AMATE にもう無い会話（404 not_found）を開くと、もう見られないことを本人の言語の案内で示す。AMATE の素の code もやり直しの button も出さず、button で会話の一覧に戻れる
- 要件詳細 RD-93: AI が返事をせずに番を終えたとき（finish_silently・stay_silent）、会話にはその呼び出しも結果も出さず、使った道具の数にも入れない。ほかの道具の行はそのまま出す

## SC-012 会話が 404 のとき: 会話の一覧に戻る
- 種類: メニュー。親: SC-011（会話（新しい会話も同じ画面））
- 行き先: 移る SC-003（patches/qm-ios/0008-not-found-notice.patch:90）
- 約束: PRM-83（RD-83）
- 要件詳細 RD-83: AMATE にもう無い会話（404 not_found）を開くと、もう見られないことを本人の言語の案内で示す。AMATE の素の code もやり直しの button も出さず、button で会話の一覧に戻れる

## SC-013 下の帯: 会話一覧
- 種類: メニュー。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 行き先: 移る SC-003（upstream/qm-ios/QM/ShellNav.swift:57）
- 約束: なし

## SC-014 下の帯: 新しい会話
- 種類: メニュー。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 行き先: 移る SC-011（upstream/qm-ios/QM/ShellNav.swift:58）
- 約束: なし

## SC-015 下の帯: Talk to QM
- 種類: メニュー。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 行き先: 移る SC-047（upstream/qm-ios/QM/ShellNav.swift:60）
- 約束: なし

## SC-016 下の帯: More
- 種類: メニュー。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 行き先: 移る SC-017（upstream/qm-ios/QM/ShellNav.swift:63）
- 約束: なし

## SC-017 More（workspace のタイル）
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 根拠: `upstream/qm-ios/QM/WorkspaceView.swift:86`
- 約束: なし

## SC-018 検索
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 根拠: `upstream/qm-ios/QM/SearchView.swift:174`
- 約束: なし

## SC-019 会話一覧の札: 検索
- 種類: メニュー。親: SC-003（会話一覧）
- 行き先: 移る SC-018（upstream/qm-ios/QM/QMApp.swift:323）
- 約束: なし

## SC-020 アカウントのメニュー: アーカイブした会話
- 種類: メニュー。親: SC-003（会話一覧）
- 行き先: 移る SC-021（upstream/qm-ios/QM/QMApp.swift:262）
- 約束: なし

## SC-021 アーカイブした会話
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 根拠: `upstream/qm-ios/QM/QMApp.swift:355`
- 約束: なし

## SC-022 More のタイル: 受信箱
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-035（upstream/qm-ios/QM/WorkspaceView.swift:76）
- 約束: なし

## SC-023 More のタイル: カレンダー（近日の表示だけ）
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-036（upstream/qm-ios/QM/WorkspaceView.swift:69）
- 約束: なし

## SC-024 More のタイル: Contexts
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-037（upstream/qm-ios/QM/WorkspaceView.swift:63）
- 約束: なし

## SC-025 More のタイル: Files
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-038（upstream/qm-ios/QM/WorkspaceView.swift:64）
- 約束: なし

## SC-026 More のタイル: Crons
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-039（upstream/qm-ios/QM/WorkspaceView.swift:65）
- 約束: なし

## SC-027 More のタイル: Webhooks
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-040（upstream/qm-ios/QM/WorkspaceView.swift:66）
- 約束: なし

## SC-028 More のタイル: Loops
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-041（upstream/qm-ios/QM/WorkspaceView.swift:75）
- 約束: なし

## SC-029 More のタイル: Keychain（AMATE の接続と資格情報）
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-042（upstream/qm-ios/QM/WorkspaceView.swift:73）
- 約束: なし

## SC-030 More のタイル: Apps
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-043（upstream/qm-ios/QM/WorkspaceView.swift:68）
- 約束: なし

## SC-031 More のタイル: Memory
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-044（upstream/qm-ios/QM/WorkspaceView.swift:77）
- 約束: なし

## SC-032 More のタイル: Skills
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-045（upstream/qm-ios/QM/WorkspaceView.swift:67）
- 約束: なし

## SC-033 More のタイル: 設定
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-046（upstream/qm-ios/QM/WorkspaceView.swift:74）
- 約束: なし

## SC-034 More のタイル: Talk to QM
- 種類: メニュー。親: SC-017（More（workspace のタイル））
- 行き先: 移る SC-047（upstream/qm-ios/QM/WorkspaceView.swift:78）
- 約束: なし

## SC-035 受信箱
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 出るとき: 身元の permissions に inbox がある
- 根拠: `upstream/qm-ios/QM/NativeInbox.swift:255`
- 約束: なし

## SC-036 カレンダー（近日の表示だけ）
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 出るとき: 身元の permissions に inbox がある
- 根拠: `upstream/qm-ios/QM/WorkspaceView.swift:70`
- 約束: なし

## SC-037 Contexts
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 根拠: `upstream/qm-ios/QM/NativeContexts.swift:95`
- 約束: なし

## SC-038 Files
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- できる操作: A-018（file の写し（端末の一時 file・D-004） / 見る）
- 根拠: `upstream/qm-ios/QM/NativeFiles.swift:273`
- 約束: なし

## SC-039 Crons
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 根拠: `upstream/qm-ios/QM/NativeCrons.swift:122`
- 約束: なし

## SC-040 Webhooks
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 根拠: `upstream/qm-ios/QM/NativeWebhooks.swift:134`
- 約束: なし

## SC-041 Loops
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 出るとき: 身元の permissions に loops がある
- 根拠: `upstream/qm-ios/QM/NativeLoops.swift:264`
- 約束: なし

## SC-042 Keychain（AMATE の接続と資格情報）
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 根拠: `upstream/qm-ios/QM/NativeKeychain.swift:145`
- 約束: なし

## SC-043 Apps
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 根拠: `upstream/qm-ios/QM/NativeApps.swift:53`
- 約束: なし

## SC-044 Memory
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 根拠: `upstream/qm-ios/QM/NativeMemory.swift:69`
- 約束: なし

## SC-045 Skills
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- 根拠: `upstream/qm-ios/QM/NativeSkills.swift:97`
- 約束: なし

## SC-046 設定
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- できる操作: A-004（見た目の選び（端末の UserDefaults の appearance） / 更新）、A-005（Web の会話だけの印（端末の UserDefaults の webOnly） / 更新）、A-013（取り込んだ配色（端末の UserDefaults の importedTheme） / 取り込む）、A-014（取り込んだ配色（端末の UserDefaults の importedTheme） / 削除）
- 根拠: `upstream/qm-ios/QM/NativeSettings.swift:107`
- 約束: なし

## SC-047 Talk to QM（声の通話）
- 種類: 画面。親: SC-001（根（会話一覧と右の面を引き出しで持つ））
- できる操作: A-019（声の通話（端末の OS の通話） / 話す）
- 根拠: `upstream/qm-ios/QM/NativeVoice.swift:829`
- 約束: なし
