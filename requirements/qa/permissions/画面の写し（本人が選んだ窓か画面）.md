# Objects × operations × permissions: 画面の写し（本人が選んだ窓か画面）

## A-026 画面の写し（本人が選んだ窓か画面） × 撮る
- Page: https://docs.amate.ai/apple/requirements/#op-A-026
- Type: 取得. Operation: 撮る. Original name: Add Picture of a Window or Screen. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-050 (一言で頼む入力欄), SC-051 (画面を選ぶ OS の窓)
- Note: 照らし合わせたい画面を見せるため。選んだ窓か画面を 1 回だけ、長い辺 2,000 画素以下で撮り、添付にする。AMATE の窓は選び手に出さず、入力欄は選んでいる間隠す（RD-92）
- Promises: PRM-92 (RD-92)
- Requirement detail RD-92: A screen picture is taken only of the window or display the person chooses in the system's picker. The app does not list or read other windows itself.
- Entry 1: 部品の画面 `入力欄の窓のボタン（SC-050）`
  - 条件: 添えた物が 10 個未満のとき
  - 根拠: `AmateMac/QuickAskView.swift:26`
- Entry 2: 部品の画面 `画面を選ぶ OS の窓（SC-051）`
  - 条件: 画面収録の許可（OS）があるとき。取り消すか Esc で入力欄に戻る
  - 根拠: `AmateMac/ScreenPicker.swift:21`
