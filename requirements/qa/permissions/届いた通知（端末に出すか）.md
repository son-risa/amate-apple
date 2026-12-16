# Objects × operations × permissions: 届いた通知（端末に出すか）

## A-006 届いた通知（端末に出すか） × 取得
- Page: https://docs.amate.ai/apple/requirements/#op-A-006
- Type: 取得. Operation: (none). Original name: willPresent. Via: 直接
- Permissions: サインイン前の人 該当しない / サインインした利用者 該当しない / 仕組み 条件つき
- External systems: X-03 (APNs)
- Promises: PRM-65 (RD-65), PRM-77 (RD-77)
- Requirement detail RD-65: The app shows only the notices that carry a conversation (a sessionId or threadRef string). Any other notice, such as an old sign-in approval request, is not shown.
- Requirement detail RD-77: Tapping an AMATE notice opens the conversation it names. A notice about the conversation already open on the screen is not shown as a banner.
- Entry 1: 内部のきっかけ `アプリが前にあるときに通知が届く`
  - 条件: 通知が sessionId か threadRef の文字列を持つときだけ出す。開いている会話の通知は出さない
  - 根拠: `Amate/AppDelegate.swift:30`
