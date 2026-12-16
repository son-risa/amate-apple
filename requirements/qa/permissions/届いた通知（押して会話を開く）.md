# Objects × operations × permissions: 届いた通知（押して会話を開く）

## A-007 届いた通知（押して会話を開く） × 取得
- Page: https://docs.amate.ai/apple/requirements/#op-A-007
- Type: 取得. Operation: (none). Original name: didReceive. Via: 直接
- Permissions: サインイン前の人 該当しない / サインインした利用者 該当しない / 仕組み 条件つき
- External systems: X-03 (APNs)
- Promises: PRM-77 (RD-77)
- Requirement detail RD-77: Tapping an AMATE notice opens the conversation it names. A notice about the conversation already open on the screen is not shown as a banner.
- Entry 1: 内部のきっかけ `通知を押す`
  - 条件: 通知が sessionId の文字列を持つとき
  - 根拠: `Amate/AppDelegate.swift:38`
