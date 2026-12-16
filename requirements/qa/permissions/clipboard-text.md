# Objects × operations × permissions: クリップボードの文字（答え・答えの表）

## A-025 クリップボードの文字（答え・答えの表） × 答えを写す
- Page: https://docs.amate.ai/apple/requirements/#op-A-025
- Type: 置換. Operation: 答えを写す. Original name: Copy. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-050 (一言で頼む入力欄)
- Note: 流れている途中は出さない。式として読まれるセルには先頭に ' を付ける
- Promises: none
- Entry 1: 部品の画面 `答えの下の Copy・⇧⌘C（SC-050）`
  - 条件: 答えが届き終わったとき。画面に見える文を写す
  - 根拠: `AmateMac/QuickAskView.swift:167`
- Entry 2: 部品の画面 `答えの下の Copy as Table（SC-050）`
  - 条件: 答えに markdown の表があるとき。表だけをタブ区切りで写す
  - 根拠: `AmateMac/QuickAskView.swift:171`
