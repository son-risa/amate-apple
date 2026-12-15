# 物×処理×権限: 通知の許可（端末の OS の許可）

## A-016 通知の許可（端末の OS の許可） × 許可を求める
- 型: 更新。処理: 許可を求める。元の名: requestAuthorization。経由: 直接
- 権限: サインイン前の人 該当しない／サインインした利用者 該当しない／仕組み 条件つき
- 外部システム: X-01（AMATE portal）
- 注: 許されたら OS に通知の登録を頼み、届いた端末の token を AMATE に登録する（/api/push/device）
- 約束: PRM-80（RD-80）
- 要件詳細 RD-80: アプリが通知の許可を求めて APNs に登録するのは、AMATE がその人に通知を送れる（push の権限がある）と返したときだけ。端末の通知の token は AMATE にだけ送る
- 入口 1: 内部のきっかけ `身元が取れたとき`
  - 条件: 身元の permissions に push があり、この account で初めて身元が取れたとき
  - 根拠: `upstream/qm-ios/QM/AppModel.swift:203`
