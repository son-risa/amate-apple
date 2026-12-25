# Objects × operations × permissions: クリップボードの画像・引き込んだ画像（添付）

## A-023 クリップボードの画像・引き込んだ画像（添付） × 添付にする
- Page: https://docs.amate.ai/apple/requirements/#op-A-023
- Type: 追加. Operation: 添付にする. Original name: Paste or drop an image. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-050 (一言で頼む入力欄)
- Note: 5,000,000 バイト以下・長い辺 2,000 画素以下の JPEG にして送る。PDF は受けない（RD-91）
- Promises: PRM-91 (RD-91), PRM-106 (RD-106), PRM-107 (RD-107)
- Requirement detail RD-91: Pasted or dropped images become JPEGs of at most 5,000,000 bytes with the longest side at most 2,000 pixels. Files over 50,000,000 bytes or images over 100,000,000 pixels are refused before they are decoded. One request takes at most 10 files.
- Requirement detail RD-106: Each attached image is uploaded first to api/blobs under its SHA-256, and only then is the request sent naming it. If the server reports a size other than what was sent, no request is sent, "AMATE did not receive the whole image. Try again." is shown, and the images and text stay. Starting over during an upload sends no request. Send waits until images still being prepared are ready, and an image added while a request is being sent waits for the next request.
- Requirement detail RD-107: Command-V in the panel pastes images whatever Caps Lock or the function key add, but not with Shift, Option or Control. It attaches copied image files, and image data only when the clipboard holds no text, so pasting text still goes to the field. What cannot be attached is said: data that is not an image ("This could not be attached as an image."), an image file that cannot be read ("This file could not be read."), and a dropped item that is not an image ("Only images can be attached.").
- Entry 1: 部品の画面 `入力欄の ⌘V（SC-050）`
  - 条件: クリップボードに画像があるとき。文字の貼り付けは欄に任せる
  - 根拠: `AmateMac/QuickAskPanel.swift:14`
- Entry 2: 部品の画面 `入力欄への引き込み（SC-050）`
  - 条件: 画像か画像の file
  - 根拠: `AmateMac/QuickAskView.swift:74`
