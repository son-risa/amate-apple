# Objects × operations × permissions: 添付（端末の file・D-003）

## A-011 添付（端末の file・D-003） × 追加
- Page: https://docs.amate.ai/apple/requirements/#op-A-011
- Type: 追加. Operation: (none). Original name: Attach files. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-011 (会話（新しい会話も同じ画面）)
- External systems: X-01 (AMATE portal)
- Note: 選んだ file を端末に写してから AMATE に上げる（/api/blobs）。写しは下書き（D-002）が指す間は残す
- Promises: PRM-73 (RD-73)
- Requirement detail RD-73: Attachments waiting to be sent are saved per account with complete file protection and left out of device backups. When the signed-in account changes, saved attachments that no draft refers to are deleted.
- Entry 1: 部品の画面 `会話の入力欄の +: カメラ（SC-011）`
  - 条件: カメラの許可（ST-013）があるとき
  - 根拠: `upstream/qm-ios/QM/UploadAttachment.swift:360`
  - Settings that apply: ST-013 (OS の許可:カメラ)
- Entry 2: 部品の画面 `会話の入力欄の +: 写真（SC-011）`
  - 条件: 写真と動画。OS の選び手を通すので、写真の許可は求めない
  - 根拠: `upstream/qm-ios/QM/UploadAttachment.swift:349`
- Entry 3: 部品の画面 `会話の入力欄の +: file（SC-011）`
  - 根拠: `upstream/qm-ios/QM/UploadAttachment.swift:363`
- Entry 4: 部品の画面 `会話の入力欄に画像を貼る（SC-011）`
  - 条件: 端末の clipboard に画像があるとき
  - 根拠: `upstream/qm-ios/QM/ComposerField.swift:71`

## A-012 添付（端末の file・D-003） × 削除
- Page: https://docs.amate.ai/apple/requirements/#op-A-012
- Type: 削除. Operation: (none). Original name: AttachmentCache.prune. Via: 直接
- Permissions: サインイン前の人 該当しない / サインインした利用者 該当しない / 仕組み 条件つき
- Promises: PRM-73 (RD-73)
- Requirement detail RD-73: Attachments waiting to be sent are saved per account with complete file protection and left out of device backups. When the signed-in account changes, saved attachments that no draft refers to are deleted.
- Entry 1: 内部のきっかけ `身元が取れ、前と違う account になったとき`
  - 条件: どの下書きからも指されない添付の写しだけを消す
  - 根拠: `upstream/qm-ios/QM/AppModel.swift:255`
