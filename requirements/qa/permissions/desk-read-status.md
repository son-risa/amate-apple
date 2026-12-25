# Objects × operations × permissions: AMATE Desk の読む状態（同じ Mac の AMATE Desk）

## A-029 AMATE Desk の読む状態（同じ Mac の AMATE Desk） × 止める
- Page: https://docs.amate.ai/apple/requirements/#op-A-029
- Type: 更新. Operation: 止める. Original name: Stop AMATE Desk Reading. Via: 尋ねた人
- Permissions: サインイン前の人 可 / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-048 (メニューバーのメニューと入力欄のキーの選び（Mac の根）)
- Note: 止めた後は、本人が AMATE Desk の側で戻すまで止まったまま
- Promises: none
- Entry 1: 部品の画面 `メニューの Stop AMATE Desk Reading（SC-048）`
  - 条件: AMATE Desk が ready のとき（サインインの有無を問わない）
  - 根拠: `AmateMac/AmateMacApp.swift:92`
  - 疑い・残り: 止めたことを確かめる試験は無い
