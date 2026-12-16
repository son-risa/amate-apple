# Objects × operations × permissions: クリップボードの画像・引き込んだ画像（添付）

## A-023 クリップボードの画像・引き込んだ画像（添付） × 添付にする
- Page: https://docs.amate.ai/apple/requirements/#op-A-023
- Type: 追加. Operation: 添付にする. Original name: Paste or drop an image. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-050 (一言で頼む入力欄)
- Note: 5,000,000 バイト以下・長い辺 2,000 画素以下の JPEG にして送る。PDF は受けない（RD-91）
- Promises: PRM-91 (RD-91)
- Requirement detail RD-91: Pasted or dropped images become JPEGs of at most 5,000,000 bytes with the longest side at most 2,000 pixels. Files over 50,000,000 bytes or images over 100,000,000 pixels are refused before they are decoded. One request takes at most 10 files.
- Entry 1: 部品の画面 `入力欄の ⌘V（SC-050）`
  - 条件: クリップボードに画像があるとき。文字の貼り付けは欄に任せる
  - 根拠: `AmateMac/QuickAskPanel.swift:14`
- Entry 2: 部品の画面 `入力欄への引き込み（SC-050）`
  - 条件: 画像か画像の file
  - 根拠: `AmateMac/QuickAskView.swift:74`
