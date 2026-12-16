# Objects × operations × permissions: 通知の許可（端末の OS の許可）

## A-016 通知の許可（端末の OS の許可） × 許可を求める
- Page: https://docs.amate.ai/apple/requirements/#op-A-016
- Type: 更新. Operation: 許可を求める. Original name: requestAuthorization. Via: 直接
- Permissions: サインイン前の人 該当しない / サインインした利用者 該当しない / 仕組み 条件つき
- External systems: X-01 (AMATE portal)
- Note: 許されたら OS に通知の登録を頼み、届いた端末の token を AMATE に登録する（/api/push/device）
- Promises: PRM-80 (RD-80)
- Requirement detail RD-80: The app asks for permission to show notifications, and registers with APNs, only when AMATE reports that the person may receive notices (the push permission). The device's notification token is sent only to AMATE.
- Entry 1: 内部のきっかけ `身元が取れたとき`
  - 条件: 身元の permissions に push があり、この account で初めて身元が取れたとき
  - 根拠: `upstream/qm-ios/QM/AppModel.swift:203`
