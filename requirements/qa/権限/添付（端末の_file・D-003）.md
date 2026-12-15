# 物×処理×権限: 添付（端末の file・D-003）

## A-011 添付（端末の file・D-003） × 追加
- 型: 追加。処理: （無し）。元の名: Attach files。経由: 尋ねた人
- 権限: サインイン前の人 口無し／サインインした利用者 可／仕組み 該当しない
- 画面: SC-011（会話（新しい会話も同じ画面））
- 外部システム: X-01（AMATE portal）
- 注: 選んだ file を端末に写してから AMATE に上げる（/api/blobs）。写しは下書き（D-002）が指す間は残す
- 約束: PRM-73（RD-73）
- 要件詳細 RD-73: 送る前の添付は account ごとに、完全な file の保護を付けて保存し、端末の backup から外す。サインインしている account が変わったら、どの下書きも指していない添付を消す
- 入口 1: 部品の画面 `会話の入力欄の +: カメラ（SC-011）`
  - 条件: カメラの許可（ST-013）があるとき
  - 根拠: `upstream/qm-ios/QM/UploadAttachment.swift:360`
  - 効く設定: ST-013（OS の許可:カメラ）
- 入口 2: 部品の画面 `会話の入力欄の +: 写真（SC-011）`
  - 条件: 写真と動画。OS の選び手を通すので、写真の許可は求めない
  - 根拠: `upstream/qm-ios/QM/UploadAttachment.swift:349`
- 入口 3: 部品の画面 `会話の入力欄の +: file（SC-011）`
  - 根拠: `upstream/qm-ios/QM/UploadAttachment.swift:363`
- 入口 4: 部品の画面 `会話の入力欄に画像を貼る（SC-011）`
  - 条件: 端末の clipboard に画像があるとき
  - 根拠: `upstream/qm-ios/QM/ComposerField.swift:71`

## A-012 添付（端末の file・D-003） × 削除
- 型: 削除。処理: （無し）。元の名: AttachmentCache.prune。経由: 直接
- 権限: サインイン前の人 該当しない／サインインした利用者 該当しない／仕組み 条件つき
- 約束: PRM-73（RD-73）
- 要件詳細 RD-73: 送る前の添付は account ごとに、完全な file の保護を付けて保存し、端末の backup から外す。サインインしている account が変わったら、どの下書きも指していない添付を消す
- 入口 1: 内部のきっかけ `身元が取れ、前と違う account になったとき`
  - 条件: どの下書きからも指されない添付の写しだけを消す
  - 根拠: `upstream/qm-ios/QM/AppModel.swift:194`
