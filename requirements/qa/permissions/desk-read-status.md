# Objects × operations × permissions: AMATE Desk の読む状態（同じ Mac の AMATE Desk）

## A-029 AMATE Desk の読む状態（同じ Mac の AMATE Desk） × 止める
- Page: https://docs.amate.ai/apple/requirements/#op-A-029
- Type: 更新. Operation: 止める. Original name: Stop AMATE Desk Reading. Via: 尋ねた人
- Permissions: サインイン前の人 可 / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-048 (メニューバーのメニューと入力欄のキーの選び（Mac の根）)
- Note: 止めた後は、本人が AMATE Desk の側で戻すまで止まったまま
- Promises: PRM-130 (RD-130)
- Requirement detail RD-130: The menu bar menu offers Stop AMATE Desk Reading only while AMATE Desk is ready. Choosing it asks AMATE Desk to stop and then checks AMATE Desk again, so the menu shows how it stands after the stop. Without a team nothing is asked, and the stop is not taken as done.
- Entry 1: 部品の画面 `メニューの Stop AMATE Desk Reading（SC-048）`
  - 条件: AMATE Desk が ready のとき（サインインの有無を問わない）
  - 根拠: `AmateMac/AmateMacApp.swift:91`
  - 疑い・残り: 本物の AMATE Desk が止まることを確かめる試験は無い（止めを頼んで確かめ直すことは TST-337〜339 が見る）
