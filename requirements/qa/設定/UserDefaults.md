# 設定: UserDefaults

## ST-004 UserDefaults:workspaceOrigin
- 置き場: 端末（UserDefaults）。範囲: 端末。変えられる人: 本人。変え方: A-003。種類: user
- 既定: 読み口の行に無し（無ければ QMBaseURL）
- 効き方: アプリが呼ぶ AMATE の portal の origin
- 効き先: ③つなぎ先（確か）
- 読む所: `upstream/qm-ios/QM/AppModel.swift:52`
- 約束: PRM-81（RD-81）
- 要件詳細 RD-81: workspace の address は、道・user 名・password・query・fragment の無い HTTPS の origin でなければならない。HTTP は開発用の build でだけ、手元と私設の network の host に限って受ける

## ST-005 UserDefaults:appearance
- 置き場: 端末（UserDefaults）。範囲: 端末。変えられる人: サインインした利用者。変え方: A-004。種類: user
- 既定: "system"
- 効き方: 画面の明暗（system・light・dark・取り込んだ配色）
- 効き先: ②結果（確か）
- 読む所: `upstream/qm-ios/QM/QMApp.swift:27`
- 約束: なし

## ST-006 UserDefaults:webOnly
- 置き場: 端末（UserDefaults）。範囲: 端末。変えられる人: サインインした利用者。変え方: A-005。種類: user
- 既定: false
- 効き方: 会話一覧に Web の会話だけを出す（一覧の要求に surface=web を付ける）
- 効き先: ②結果（確か）
- 読む所: `upstream/qm-ios/QM/QMApp.swift:28`
- 約束: なし

## ST-008 UserDefaults:AmateUITestSession
- 置き場: 端末（起動の引数）。範囲: 端末。変えられる人: 運用者（UI 試験）。変え方: 無し（起動の引数 -AmateUITestSession）。種類: test
- 既定: 読み口の行に無し
- 効き方: Debug の build だけで、渡した token を workspace の session として Keychain に書く。UI 試験が偽の workspace に入るため
- 効き先: ④土台（確か）
- 読む所: `Amate/AmateApp.swift:21`
- 約束: なし

## ST-009 UserDefaults:importedTheme
- 置き場: 端末（UserDefaults）。範囲: 端末。変えられる人: サインインした利用者。変え方: A-013。種類: user
- 既定: 読み口の行に無し
- 効き方: 取り込んだ配色。見た目（ST-005）が custom のとき画面の色になる
- 効き先: ②結果（確か）
- 読む所: `upstream/qm-ios/QM/NativeTheme.swift:121`
- 約束: なし

## ST-010 UserDefaults:model-picks
- 置き場: 端末（UserDefaults）。範囲: 端末。変えられる人: サインインした利用者。変え方: A-015。種類: user
- 既定: 読み口の行に無し
- 効き方: 会話の Model and effort に出すモデル・effort・fast の組。鍵は model-picks:<workspace の origin> で、origin ごとに分かれる
- 効き先: ②結果（確か）
- 読む所: `upstream/qm-ios/QM/ModelPicks.swift:16`
- 約束: なし

## ST-014 UserDefaults:quickAskShortcut
- 置き場: 端末（UserDefaults）。範囲: 端末。変えられる人: サインインした利用者。変え方: A-022。種類: user
- 既定: ⌥⌘A
- 効き方: 入力欄を開くキー。⌥⌘A・⌃⌥⌘A・⌥Space から選ぶ（Mac）
- 効き先: ①入口（確か）
- 読む所: `AmateMac/HotKey.swift:51`
- 約束: PRM-88（RD-88）
- 要件詳細 RD-88: サインインしている間は、決めたキー（選ばなければ ⌥⌘A）で、どの app の前にも入力欄を出す。サインインしていないときは、入力欄の代わりに RD-87 の小さな窓を出す。このキーは、アクセシビリティと入力監視の許可を要しない
