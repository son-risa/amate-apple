# Objects × operations × permissions: workspace の origin（端末の UserDefaults の workspaceOrigin）

## A-003 workspace の origin（端末の UserDefaults の workspaceOrigin） × workspace を変える
- Page: https://docs.amate.ai/apple/requirements/#op-A-003
- Type: 置換. Operation: workspace を変える. Original name: Change workspace. Via: 尋ねた人
- Permissions: サインイン前の人 可 / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-008 (workspace を変える画面)
- Note: 今と違う origin に替えても、前の workspace のサインインと下書きは端末に残し、通知の登録だけ外す。前の workspace から抜けるのはサインイン済みの一覧から（RD-68）
- Promises: PRM-81 (RD-81)
- Requirement detail RD-81: A workspace address must be an HTTPS origin with no path, user name, password, query or fragment. Plain HTTP is accepted only in development builds, and only for local and private-network hosts.
- Entry 1: 部品の画面 `workspace を変える画面（SC-008）`
  - 条件: https の origin（path・query・利用者の名を持たない）。Debug の build では http の localhost と私設の address も受ける（ST-003）
  - 根拠: `upstream/qm-ios/QM/WorkspacePicker.swift:192`
  - Settings that apply: ST-003 (build の構成（Debug・Release）)
