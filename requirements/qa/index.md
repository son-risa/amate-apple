# amate index

This file and every path it points to are relative to this folder. The answering rules are in SKILL.md and answering.md.

## Which file to read for which question

- `permissions/<object>.md` (26 operations): objects × operations × permissions. "Who can do this operation?" Look the object up in "Object index" below. Permission columns: サインイン前の人, サインインした利用者, 仕組み.
- `screens/<surface>.md` (51 rows): screens and menus. "Where do I do it from?"
- `settings/<name head>.md` (14 rows): settings. "What is this setting?", "What is the default?", "Which entries does it affect?" Look the name up in "Settings index" below.
- `external/<id>.md` (6 external systems, 114 external objects × operations): "Which outside systems does it connect to?", "What does it do there?", "What happens when one fails?"
- `data/<table>.md` (4 tables): "Where is it recorded?", "Which operations read or write this table?"
- `steps.md`: "To make something possible, who does what, in order?" Answer only for the goals written there.
- `details.md`: rules a test can turn red, and the promises that guard them. "Is this behavior guaranteed?"
- `nonfunctional.md`: non-functional requirements (uptime, speed, security and so on).
- `legend.md`: read only when unsure what a mark or a field means.

## Object index

A word the indexes do not hold (another wording, a path name, a setting value and so on) may be searched for as text across every file in this folder.

| object | file | operations | entries |
|---|---|---|---|
| portal の session（端末の Keychain の項目） | `permissions/portal_の_session（端末の_Keychain_の項目）.md` | A-001 サインインする, A-002 サインアウトする | `サインインの画面の Sign in（SC-002）`, `アカウントのメニューの Sign out（SC-005）の確かめの dialog`, `AMATE の答えが 401 のとき` |
| workspace の origin（端末の UserDefaults の workspaceOrigin） | `permissions/workspace_の_origin（端末の_UserDefaults_の_workspaceOrigin）.md` | A-003 workspace を変える | `workspace を変える画面（SC-008）` |
| 見た目の選び（端末の UserDefaults の appearance） | `permissions/見た目の選び（端末の_UserDefaults_の_appearance）.md` | A-004 更新 | `アカウントのメニューの App appearance（SC-006）`, `設定の Theme（SC-046）`, `設定の Use imported theme（SC-046）` |
| Web の会話だけの印（端末の UserDefaults の webOnly） | `permissions/Web_の会話だけの印（端末の_UserDefaults_の_webOnly）.md` | A-005 更新 | `アカウントのメニューの Web conversations only（SC-007）`, `設定の Web conversations only（SC-046）`, `会話一覧が空のときの Show all conversations（SC-003）` |
| 届いた通知（端末に出すか） | `permissions/届いた通知（端末に出すか）.md` | A-006 取得 | `アプリが前にあるときに通知が届く` |
| 届いた通知（押して会話を開く） | `permissions/届いた通知（押して会話を開く）.md` | A-007 取得 | `通知を押す` |
| 下書き（端末の file・D-002） | `permissions/下書き（端末の_file・D-002）.md` | A-008 更新, A-009 一覧, A-010 取得 | `会話の入力欄（SC-011）`, `会話一覧（SC-003）`, `会話を開く（SC-011）` |
| 添付（端末の file・D-003） | `permissions/添付（端末の_file・D-003）.md` | A-011 追加, A-012 削除 | `会話の入力欄の +: カメラ（SC-011）`, `会話の入力欄の +: 写真（SC-011）`, `会話の入力欄の +: file（SC-011）`, `会話の入力欄に画像を貼る（SC-011）`, `身元が取れ、前と違う account になったとき` |
| 取り込んだ配色（端末の UserDefaults の importedTheme） | `permissions/取り込んだ配色（端末の_UserDefaults_の_importedTheme）.md` | A-013 取り込む, A-014 削除 | `設定の Import theme file（SC-046）`, `設定の Remove imported theme（SC-046）` |
| モデルの選び（端末の UserDefaults の model-picks:<origin>） | `permissions/モデルの選び（端末の_UserDefaults_の_model-picks_origin_）.md` | A-015 更新 | `会話の Model and effort（SC-011）` |
| 通知の許可（端末の OS の許可） | `permissions/通知の許可（端末の_OS_の許可）.md` | A-016 許可を求める | `身元が取れたとき` |
| 録音（端末の一時 file・D-004） | `permissions/録音（端末の一時_file・D-004）.md` | A-017 録る | `会話の入力欄のマイク（SC-011）` |
| file の写し（端末の一時 file・D-004） | `permissions/file_の写し（端末の一時_file・D-004）.md` | A-018 見る | `会話の添付を押す（SC-011）`, `Files の行を押す（SC-038）` |
| 声の通話（端末の OS の通話） | `permissions/声の通話（端末の_OS_の通話）.md` | A-019 話す | `Talk to QM の画面（SC-047）` |
| Mac の portal の session（端末の Keychain の項目） | `permissions/Mac_の_portal_の_session（端末の_Keychain_の項目）.md` | A-020 サインインする, A-021 サインアウトする | `メニューの Sign In to AMATE…（SC-048）`, `開き直しの窓の Sign In to AMATE…（SC-049）`, `メニューの Sign Out of AMATE（SC-048）` |
| 入力欄を開くキー（端末の UserDefaults の quickAskShortcut） | `permissions/入力欄を開くキー（端末の_UserDefaults_の_quickAskShortcut）.md` | A-022 変える | `メニューの Shortcut to Ask（SC-048）` |
| クリップボードの画像・引き込んだ画像（添付） | `permissions/クリップボードの画像・引き込んだ画像（添付）.md` | A-023 添付にする | `入力欄の ⌘V（SC-050）`, `入力欄への引き込み（SC-050）` |
| ほかの app で選んだ文字（サービスの Ask AMATE） | `permissions/ほかの_app_で選んだ文字（サービスの_Ask_AMATE）.md` | A-024 受け取る | `サービスの Ask AMATE（OS のメニュー）` |
| クリップボードの文字（答え・答えの表） | `permissions/クリップボードの文字（答え・答えの表）.md` | A-025 答えを写す | `答えの下の Copy・⇧⌘C（SC-050）`, `答えの下の Copy as Table（SC-050）` |
| 画面の写し（本人が選んだ窓か画面） | `permissions/画面の写し（本人が選んだ窓か画面）.md` | A-026 撮る | `入力欄の窓のボタン（SC-050）`, `画面を選ぶ OS の窓（SC-051）` |

## Screen index

| surface | file |
|---|---|
| iPhone のアプリ | `screens/iPhone_のアプリ.md` |
| Mac のアプリ | `screens/Mac_のアプリ.md` |

## Settings index

| setting | name | file |
|---|---|---|
| ST-001 | xcconfig:QM_BASE_URL | `settings/xcconfig.md` |
| ST-002 | project.yml:APS_ENVIRONMENT | `settings/project.yml.md` |
| ST-003 | build の構成（Debug・Release） | `settings/other.md` |
| ST-004 | UserDefaults:workspaceOrigin | `settings/UserDefaults.md` |
| ST-005 | UserDefaults:appearance | `settings/UserDefaults.md` |
| ST-006 | UserDefaults:webOnly | `settings/UserDefaults.md` |
| ST-007 | アプリの言語 | `settings/other.md` |
| ST-008 | UserDefaults:AmateUITestSession | `settings/UserDefaults.md` |
| ST-009 | UserDefaults:importedTheme | `settings/UserDefaults.md` |
| ST-010 | UserDefaults:model-picks | `settings/UserDefaults.md` |
| ST-011 | OS の許可:通知 | `settings/OS_の許可.md` |
| ST-012 | OS の許可:マイク | `settings/OS_の許可.md` |
| ST-013 | OS の許可:カメラ | `settings/OS_の許可.md` |
| ST-014 | UserDefaults:quickAskShortcut | `settings/UserDefaults.md` |

## External system index

| id | name | file |
|---|---|---|
| X-01 | AMATE portal | `external/X-01.md` |
| X-02 | rust-idp（AMATE のサインイン） | `external/X-02.md` |
| X-03 | APNs | `external/X-03.md` |
| X-04 | OpenAI（声の通話） | `external/X-04.md` |
| X-05 | composio（接続アプリと Slack の認可） | `external/X-05.md` |
| X-06 | 接続アプリの logo の配信元 | `external/X-06.md` |

## Data model index

| id | table | file |
|---|---|---|
| D-001 | portal-session | `data/portal-session.md` |
| D-002 | drafts | `data/drafts.md` |
| D-003 | attachments | `data/attachments.md` |
| D-004 | temporary-files | `data/temporary-files.md` |

## Source

- repo: son-risa/amate-apple (the version is the commit that holds this folder)
- seven-lists folder: site/requirements/data
- page: https://docs.amate.ai/apple/requirements/ (each ID's "Page:" line links to its row there)
- promises: 32 active (0 retired, 32 in all)
- Details are in `source.json`.
