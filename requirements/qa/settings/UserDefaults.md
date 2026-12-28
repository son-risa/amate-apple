# Settings: UserDefaults

## ST-004 UserDefaults:workspaceOrigin
- Page: https://docs.amate.ai/apple/requirements/#st-ST-004
- Stored in: 端末（UserDefaults）. Scope: 端末. Who can change it: 本人. How to change it: A-003. Kind: user
- Default: 読み口の行に無し（無ければ QMBaseURL）
- Effect: アプリが呼ぶ AMATE の portal の origin
- Applies to: ③つなぎ先 (確か)
- Read at: `upstream/qm-ios/QM/AppModel.swift:55`
- Promises: PRM-81 (RD-81)
- Requirement detail RD-81: A workspace address must be an HTTPS origin with no path, user name, password, query or fragment. Plain HTTP is accepted only in development builds, and only for local and private-network hosts.

## ST-005 UserDefaults:appearance
- Page: https://docs.amate.ai/apple/requirements/#st-ST-005
- Stored in: 端末（UserDefaults）. Scope: 端末. Who can change it: サインインした利用者. How to change it: A-004. Kind: user
- Default: "system"
- Effect: 画面の明暗（system・light・dark・取り込んだ配色）
- Applies to: ②結果 (確か)
- Read at: `upstream/qm-ios/QM/QMApp.swift:27`
- Promises: PRM-132 (RD-132)
- Requirement detail RD-132: The imported colors are applied only while the appearance setting is custom. With system, light, dark or nothing set, no imported palette is applied even when one is kept on the device.

## ST-006 UserDefaults:webOnly
- Page: https://docs.amate.ai/apple/requirements/#st-ST-006
- Stored in: 端末（UserDefaults）. Scope: 端末. Who can change it: サインインした利用者. How to change it: A-005. Kind: user
- Default: false
- Effect: 会話一覧に Web の会話だけを出す（一覧の要求に surface=web を付ける）
- Applies to: ②結果 (確か)
- Read at: `upstream/qm-ios/QM/QMApp.swift:28`
- Promises: PRM-133 (RD-133)
- Requirement detail RD-133: With Web only on, the conversation list shows only Web conversations and the list request carries surface=web. With it off, all conversations show and the request carries no surface.

## ST-008 UserDefaults:AmateUITestSession
- Page: https://docs.amate.ai/apple/requirements/#st-ST-008
- Stored in: 端末（起動の引数）. Scope: 端末. Who can change it: 運用者（UI 試験）. How to change it: 無し（起動の引数 -AmateUITestSession）. Kind: test
- Default: 読み口の行に無し
- Effect: Debug の build だけで、渡した token を workspace の session として Keychain に書く。UI 試験が偽の workspace に入るため
- Applies to: ④土台 (確か)
- Read at: `Amate/AmateApp.swift:21`
- Promises: none

## ST-009 UserDefaults:importedTheme
- Page: https://docs.amate.ai/apple/requirements/#st-ST-009
- Stored in: 端末（UserDefaults）. Scope: 端末. Who can change it: サインインした利用者. How to change it: A-013. Kind: user
- Default: 読み口の行に無し
- Effect: 取り込んだ配色。見た目（ST-005）が custom のとき画面の色になる
- Applies to: ②結果 (確か)
- Read at: `upstream/qm-ios/QM/NativeTheme.swift:121`
- Promises: PRM-134 (RD-134)
- Requirement detail RD-134: An imported theme is kept on the device and read back on the next start. Removing it deletes it, and a stored value that cannot be read counts as no theme.

## ST-010 UserDefaults:model-picks
- Page: https://docs.amate.ai/apple/requirements/#st-ST-010
- Stored in: 端末（UserDefaults）. Scope: 端末. Who can change it: サインインした利用者. How to change it: A-015. Kind: user
- Default: 読み口の行に無し
- Effect: 会話の Model and effort に出すモデル・effort・fast の組。鍵は model-picks:<workspace の origin> で、origin ごとに分かれる
- Applies to: ②結果 (確か)
- Read at: `upstream/qm-ios/QM/ModelPicks.swift:16`
- Promises: PRM-135 (RD-135)
- Requirement detail RD-135: The model picks are kept on the device per workspace address. Picks saved for one address come back for that address and do not appear for another.

## ST-014 UserDefaults:quickAskShortcut
- Page: https://docs.amate.ai/apple/requirements/#st-ST-014
- Stored in: 端末（UserDefaults）. Scope: 端末. Who can change it: サインインした利用者. How to change it: A-022. Kind: user
- Default: ⌥⌘A
- Effect: 入力欄を開くキー。⌥⌘A・⌃⌥⌘A・⌥Space から選ぶ（Mac）
- Applies to: ①入口 (確か)
- Read at: `AmateMac/HotKey.swift:51`
- Promises: PRM-88 (RD-88), PRM-96 (RD-96)
- Requirement detail RD-88: While the person is signed in, a shortcut, Option-Command-A unless the person picks another, opens the request panel in front of any app. Signed out, it shows the small window of RD-87 instead. The shortcut needs no Accessibility or Input Monitoring permission.
- Requirement detail RD-96: When another app already holds the chosen shortcut, the menu says so, naming the keys and asking the person to choose another shortcut; any other registration error names the keys and the error number. Choosing a shortcut that registers clears the message.
