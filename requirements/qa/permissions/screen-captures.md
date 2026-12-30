# Objects × operations × permissions: 画面の写し（本人が選んだ窓か画面）

## A-026 画面の写し（本人が選んだ窓か画面） × 撮る
- Page: https://docs.amate.ai/apple/requirements/#op-A-026
- Type: 取得. Operation: 撮る. Original name: Add Picture of a Window or Screen. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-050 (一言で頼む入力欄), SC-051 (画面を選ぶ OS の窓)
- Note: 照らし合わせたい画面を見せるため。選んだ窓か画面を 1 回だけ、長い辺 2,000 画素以下で撮り、添付にする。AMATE の窓は選び手に出さず、入力欄は選んでいる間隠す（RD-92）
- Promises: PRM-92 (RD-92), PRM-106 (RD-106), PRM-108 (RD-108), PRM-142 (RD-142)
- Requirement detail RD-92: For a screen picture, the app takes only the window or display the person chooses in the system's picker; it does not list or read other windows to make one.
- Requirement detail RD-106: Each attached image is uploaded first to api/blobs under its SHA-256, and only then is the request sent naming it. If the server reports a size other than what was sent, no request is sent, "AMATE did not receive the whole image. Try again." is shown, and the images and text stay. Starting over during an upload sends no request. Send waits until images still being prepared are ready, and an image added while a request is being sent waits for the next request.
- Requirement detail RD-108: A picture of the screen is captured with its longest side at most 2,000 pixels and kept as a JPEG within the limits of RD-91. It is attached as screen-N.jpg, numbers not reused, counting toward the 10 files. When it cannot be taken, "The picture of the screen could not be taken." is shown. A picture that arrives after the request was started over is dropped.
- Requirement detail RD-142: While the screen picker is open, the request panel steps aside, so it neither covers the picker nor shows in a picture of the screen, and it comes back however the picker ends, cancelling included. Asking for a screen picture again while the picker is open does nothing.
- Entry 1: 部品の画面 `入力欄の窓のボタン（SC-050）`
  - 条件: 添えた物が 10 個未満のとき
  - 根拠: `AmateMac/QuickAskView.swift:26`
- Entry 2: 部品の画面 `画面を選ぶ OS の窓（SC-051）`
  - 条件: 画面収録の許可（OS）があるとき。取り消すか Esc で入力欄に戻る
  - 根拠: `AmateMac/ScreenPicker.swift:28`
