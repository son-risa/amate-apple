# Objects × operations × permissions: モデルの選び（端末の UserDefaults の model-picks:<origin>）

## A-015 モデルの選び（端末の UserDefaults の model-picks:<origin>） × 更新
- Page: https://docs.amate.ai/apple/requirements/#op-A-015
- Type: 更新. Operation: (none). Original name: Model and effort. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-011 (会話（新しい会話も同じ画面）)
- Note: 一覧に出すモデル・effort・fast の組を workspace の origin ごとに残す。会話で選んだ runtime は下書き（A-008）に残す
- Promises: PRM-135 (RD-135)
- Requirement detail RD-135: The model picks are kept on the device per workspace address. Picks saved for one address come back for that address and do not appear for another.
- Entry 1: 部品の画面 `会話の Model and effort（SC-011）`
  - 条件: AMATE の runtime の設定にモデルがあるとき
  - 根拠: `upstream/qm-ios/QM/ChatView.swift:1027`
