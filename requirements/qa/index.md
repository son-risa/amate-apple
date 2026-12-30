# amate index

This file and every path it points to are relative to this folder. The answering rules are in SKILL.md and answering.md.

## Which file to read for which question

- `permissions/<object>.md` (37 operations): objects × operations × permissions. "Who can do this operation?" Look the object up in "Object index" below. Permission columns: サインイン前の人, サインインした利用者, 仕組み.
- `screens/<surface>.md` (55 rows): screens and menus. "Where do I do it from?"
- `settings/<name head>.md` (14 rows): settings. "What is this setting?", "What is the default?", "Which entries does it affect?" Look the name up in "Settings index" below.
- `external/<id>.md` (7 external systems, 113 external objects × operations): "Which outside systems does it connect to?", "What does it do there?", "What happens when one fails?"
- `data/<table>.md` (6 tables): "Where is it recorded?", "Which operations read or write this table?"
- `steps.md`: "To make something possible, who does what, in order?" Answer only for the goals written there.
- `details.md`: rules a test can turn red, and the promises that guard them. "Is this behavior guaranteed?"
- `nonfunctional.md`: non-functional requirements (uptime, speed, security and so on).
- `no-detail.md`: rows decided to have no requirement detail, and why.
- `legend.md`: read only when unsure what a mark or a field means.

## Object index

A word the indexes do not hold (another wording, a path name, a setting value and so on) may be searched for as text across every file in this folder.

| object | file | operations | entries |
|---|---|---|---|
| portal の session（端末の Keychain の項目） | `permissions/portal-session.md` | A-001 サインインする, A-002 サインアウトする | `サインインの画面の Sign in（SC-002）`, `アカウントのメニューの Sign out（SC-005）の確かめの dialog`, `AMATE の答えが 401 のとき` |
| workspace の origin（端末の UserDefaults の workspaceOrigin） | `permissions/workspace-origin.md` | A-003 workspace を変える | `workspace を変える画面（SC-008）` |
| 見た目の選び（端末の UserDefaults の appearance） | `permissions/appearance.md` | A-004 更新 | `アカウントのメニューの App appearance（SC-006）`, `設定の Theme（SC-046）`, `設定の Use imported theme（SC-046）` |
| Web の会話だけの印（端末の UserDefaults の webOnly） | `permissions/web-only-flag.md` | A-005 更新 | `アカウントのメニューの Web conversations only（SC-007）`, `設定の Web conversations only（SC-046）`, `会話一覧が空のときの Show all conversations（SC-003）` |
| 届いた通知（端末に出すか） | `permissions/notifications-presentation.md` | A-006 取得 | `アプリが前にあるときに通知が届く` |
| 届いた通知（押して会話を開く） | `permissions/notifications-tap-to-open.md` | A-007 取得 | `通知を押す` |
| 下書き（端末の file・D-002） | `permissions/drafts.md` | A-008 更新, A-009 一覧, A-010 取得 | `会話の入力欄（SC-011）`, `会話一覧（SC-003）`, `会話を開く（SC-011）` |
| 添付（端末の file・D-003） | `permissions/attachments.md` | A-011 追加, A-012 削除 | `会話の入力欄の +: カメラ（SC-011）`, `会話の入力欄の +: 写真（SC-011）`, `会話の入力欄の +: file（SC-011）`, `会話の入力欄に画像を貼る（SC-011）`, `身元が取れ、前と違う account になったとき` |
| 取り込んだ配色（端末の UserDefaults の importedTheme） | `permissions/imported-theme.md` | A-013 取り込む, A-014 削除 | `設定の Import theme file（SC-046）`, `設定の Remove imported theme（SC-046）` |
| モデルの選び（端末の UserDefaults の model-picks:<origin>） | `permissions/model-picks.md` | A-015 更新 | `会話の Model and effort（SC-011）` |
| 通知の許可（端末の OS の許可） | `permissions/notification-permission.md` | A-016 許可を求める | `身元が取れたとき` |
| 録音（端末の一時 file・D-004） | `permissions/recordings.md` | A-017 録る | `会話の入力欄のマイク（SC-011）` |
| file の写し（端末の一時 file・D-004） | `permissions/file-copies.md` | A-018 見る | `会話の添付を押す（SC-011）`, `Files の行を押す（SC-038）` |
| 声の通話（端末の OS の通話） | `permissions/voice-calls.md` | A-019 話す | `Talk to QM の画面（SC-047）` |
| Mac の portal の session（端末の Keychain の項目） | `permissions/mac-portal-session.md` | A-020 サインインする, A-021 サインアウトする | `メニューの Sign In to AMATE…（SC-048）`, `開き直しの窓の Sign In to AMATE…（SC-049）`, `メニューの Sign Out of AMATE（SC-048）` |
| 入力欄を開くキー（端末の UserDefaults の quickAskShortcut） | `permissions/quick-ask-shortcut.md` | A-022 変える | `メニューの Shortcut to Ask（SC-048）` |
| クリップボードの画像・引き込んだ画像（添付） | `permissions/clipboard-and-dropped-images.md` | A-023 添付にする | `入力欄の ⌘V（SC-050）`, `入力欄への引き込み（SC-050）` |
| ほかの app で選んだ文字（サービスの Ask AMATE） | `permissions/text-selected-in-other-apps.md` | A-024 受け取る | `サービスの Ask AMATE（OS のメニュー）` |
| クリップボードの文字（答え・答えの表） | `permissions/clipboard-text.md` | A-025 答えを写す | `答えの下の Copy・⇧⌘C（SC-050）`, `答えの下の Copy as Table（SC-050）` |
| 画面の写し（本人が選んだ窓か画面） | `permissions/screen-captures.md` | A-026 撮る | `入力欄の窓のボタン（SC-050）`, `画面を選ぶ OS の窓（SC-051）` |
| ほかの app の画面（AMATE Desk の一覧に載せた app・同じ Mac） | `permissions/desk-listed-apps.md` | A-027 読む | `AI の回の中で ui__mac_desk_read が呼ばれる` |
| AMATE Desk の一歩の記録（端末の file・D-005） | `permissions/desk-journal.md` | A-028 開いて確かめる | `アプリの起動` |
| AMATE Desk の読む状態（同じ Mac の AMATE Desk） | `permissions/desk-read-status.md` | A-029 止める | `メニューの Stop AMATE Desk Reading（SC-048）` |
| AMATE Desk の状態（同じ Mac の AMATE Desk） | `permissions/desk-status.md` | A-030 確かめる | `メニューの Check AMATE Desk（SC-048）` |
| AMATE Desk の読む一歩（AMATE Desk 自身・一覧の app） | `permissions/desk-own-read-step.md` | A-031 読む・スクロール・選ぶ |  |
| AMATE Desk の読んでよい app の一覧（AMATE Desk 自身） | `permissions/desk-own-listed-apps.md` | A-032 足す, A-033 外す | `Apps AMATE May Read の Add App…（SC-053）`, `Add <app> Anyway の注意（SC-054）`, `Apps AMATE May Read の Remove from List（SC-053）` |
| AMATE Desk の読む状態（AMATE Desk 自身） | `permissions/desk-own-read-state.md` | A-034 止める, A-035 戻す | `読んでいる間の窓の Stop Reading（SC-055）`, `メニューの Stop Reading（SC-052）`, `Apps AMATE May Read の Resume（SC-053）`, `メニューの Resume（SC-052）` |
| AMATE Desk の状態（AMATE Desk 自身） | `permissions/desk-own-status.md` | A-036 答える | `メニューの Check Again（SC-052）` |
| AMATE Desk の許し（AMATE Desk 自身） | `permissions/desk-own-permissions.md` | A-037 頼む・背景を許す | `メニューの Ask for Permissions…（SC-052）`, `メニューの Allow in the Background（SC-052）` |

## Screen index

| surface | file |
|---|---|
| iPhone のアプリ | `screens/iphone-app.md` |
| Mac のアプリ | `screens/mac-app.md` |
| AMATE Desk のアプリ | `screens/AMATE_Desk_のアプリ.md` |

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
| X-07 | AMATE Desk（同じ Mac の読む係の app） | `external/X-07.md` |

## Data model index

| id | table | file |
|---|---|---|
| D-001 | portal-session | `data/portal-session.md` |
| D-002 | drafts | `data/drafts.md` |
| D-003 | attachments | `data/attachments.md` |
| D-004 | temporary-files | `data/temporary-files.md` |
| D-005 | desk-journal | `data/desk-journal.md` |
| D-006 | desk-settings | `data/desk-settings.md` |

## Source

- repo: son-risa/amate-apple (the version is the commit that holds this folder)
- seven-lists folder: site/requirements/data
- page: https://docs.amate.ai/apple/requirements/ (each ID's "Page:" line links to its row there)
- promises: 82 active (0 retired, 82 in all)
- Details are in `source.json`.
