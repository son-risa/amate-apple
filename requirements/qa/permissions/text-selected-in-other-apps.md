# Objects × operations × permissions: ほかの app で選んだ文字（サービスの Ask AMATE）

## A-024 ほかの app で選んだ文字（サービスの Ask AMATE） × 受け取る
- Page: https://docs.amate.ai/apple/requirements/#op-A-024
- Type: 取得. Operation: 受け取る. Original name: Ask AMATE. Via: 直接
- Permissions: サインイン前の人 条件つき / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-050 (一言で頼む入力欄)
- Note: 文字は頼みではなく参考の資料として送る（RD-90）
- Promises: PRM-90 (RD-90), PRM-97 (RD-97)
- Requirement detail RD-90: Services > Ask AMATE hands text selected in another app to the panel as reference material, not as the request itself, up to 20,000 UTF-16 units.
- Requirement detail RD-97: Services > Ask AMATE always keeps the selected text for the request. Signed in, it opens the request panel; signed out, it shows the welcome window of RD-87, and the text waits for the panel that opens after signing in.
- Entry 1: 部品の画面 `サービスの Ask AMATE（OS のメニュー）`
  - 条件: サインインの前に選んだ文字は、サインインの後に入力欄に出る
  - 根拠: `project.yml:147`
