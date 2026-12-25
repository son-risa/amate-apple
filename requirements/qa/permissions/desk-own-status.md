# Objects × operations × permissions: AMATE Desk の状態（AMATE Desk 自身）

## A-036 AMATE Desk の状態（AMATE Desk 自身） × 答える
- Page: https://docs.amate.ai/apple/requirements/#op-A-036
- Type: 取得. Operation: 答える. Original name: status. Via: 本人
- Permissions: サインイン前の人 可 / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-052 (AMATE Desk のメニューバーのメニュー（AMATE Desk 自身の根）)
- Note: 版・許し（Accessibility・Screen Recording）・背景で動くか・止めた印・一覧を返す。AMATE 側の A-030 が聞く
- Promises: PRM-128 (RD-128), PRM-129 (RD-129)
- Requirement detail RD-128: AMATE Desk accepts a connection only from AMATE signed by the same team, and AMATE accepts only AMATE Desk signed by the same team. The service sits in the app group of AMATE, and without a team there is no listener at all.
- Requirement detail RD-129: AMATE Desk is ready only when the link version matches, Accessibility and Screen Recording are allowed and it is allowed to run in the background, which needs it to be in an Applications folder. Its menu says in words whether each is allowed, shows only the background line when the permissions could not be read, and shows the hint to ask for permissions only when one is missing.
- Entry 1: 部品の画面 `メニューの Check Again（SC-052）`
  - 根拠: `AmateDesk/AmateDeskApp.swift:138`
