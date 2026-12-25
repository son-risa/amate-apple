# Objects × operations × permissions: AMATE Desk の状態（同じ Mac の AMATE Desk）

## A-030 AMATE Desk の状態（同じ Mac の AMATE Desk） × 確かめる
- Page: https://docs.amate.ai/apple/requirements/#op-A-030
- Type: 取得. Operation: 確かめる. Original name: Check AMATE Desk. Via: 尋ねた人
- Permissions: サインイン前の人 可 / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-048 (メニューバーのメニューと入力欄のキーの選び（Mac の根）)
- Note: 答えが無ければ、入っているかを LaunchServices で見分ける
- Promises: PRM-120 (RD-120)
- Requirement detail RD-120: The menu bar menu shows AMATE Desk's state as not installed, installed but not answering, needs setting up (accessibility or screen recording missing), or ready; then when it was last checked and why it is not offered; then Check AMATE Desk, which shows that a check is running until every check ends, and keeps the newest answer.
- Entry 1: 部品の画面 `メニューの Check AMATE Desk（SC-048）`
  - 条件: 確かめている間は文字に替わる（サインインの有無を問わない）
  - 根拠: `AmateMac/AmateMacApp.swift:87`
