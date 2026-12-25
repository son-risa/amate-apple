# Objects × operations × permissions: AMATE Desk の許し（AMATE Desk 自身）

## A-037 AMATE Desk の許し（AMATE Desk 自身） × 頼む・背景を許す
- Page: https://docs.amate.ai/apple/requirements/#op-A-037
- Type: 更新. Operation: 頼む・背景を許す. Original name: Ask for Permissions… / Allow in the Background. Via: 本人
- Permissions: サインイン前の人 可 / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-052 (AMATE Desk のメニューバーのメニュー（AMATE Desk 自身の根）)
- Note: 背景で動かすには、AMATE Desk が Applications（/Applications か ~/Applications）にあること
- Promises: PRM-129 (RD-129)
- Requirement detail RD-129: AMATE Desk is ready only when the link version matches, Accessibility and Screen Recording are allowed and it is allowed to run in the background, which needs it to be in an Applications folder. Its menu says in words whether each is allowed, shows only the background line when the permissions could not be read, and shows the hint to ask for permissions only when one is missing.
- Entry 1: 部品の画面 `メニューの Ask for Permissions…（SC-052）`
  - 根拠: `AmateDesk/AmateDeskApp.swift:133`
- Entry 2: 部品の画面 `メニューの Allow in the Background（SC-052）`
  - 条件: 背景で動くことが許されていないとき
  - 根拠: `AmateDesk/AmateDeskApp.swift:136`
