# 物×処理×権限: file の写し（端末の一時 file・D-004）

## A-018 file の写し（端末の一時 file・D-004） × 見る
- 型: 追加。処理: 見る。元の名: File preview。経由: 尋ねた人
- 権限: サインイン前の人 口無し／サインインした利用者 可／仕組み 該当しない
- 画面: SC-011（会話（新しい会話も同じ画面））、SC-038（Files）
- 外部システム: X-01（AMATE portal）
- 注: AMATE から file を落として（/api/files/:id/content）一時 file にし、OS の preview で開く。閉じると消す
- 約束: PRM-74（RD-74）
- 要件詳細 RD-74: 音声入力の録音と、preview で開いた file の写しは、完全な file の保護を付けた一時 file にする。録音は文字にし終えたか取り消したときに、preview の写しは preview を閉じたときに消す
- 入口 1: 部品の画面 `会話の添付を押す（SC-011）`
  - 根拠: `upstream/qm-ios/QM/ChatView.swift:782`
- 入口 2: 部品の画面 `Files の行を押す（SC-038）`
  - 根拠: `upstream/qm-ios/QM/NativeFiles.swift:247`
