# Objects × operations × permissions: クリップボードの文字（答え・答えの表）

## A-025 クリップボードの文字（答え・答えの表） × 答えを写す
- Page: https://docs.amate.ai/apple/requirements/#op-A-025
- Type: 置換. Operation: 答えを写す. Original name: Copy. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-050 (一言で頼む入力欄)
- Note: 流れている途中は出さない。式として読まれるセルには先頭に ' を付ける
- Promises: PRM-103 (RD-103), PRM-104 (RD-104), PRM-105 (RD-105)
- Requirement detail RD-103: The reply is shown with its inline Markdown, keeping only https links. Copy (Shift-Command-C) is offered only once the reply has stopped coming and has text; it puts the reply's text as the panel shows it, without the Markdown marks, on the clipboard as plain text only, replacing whatever was there.
- Requirement detail RD-104: Copy as Table is offered only when the reply holds a Markdown table outside code blocks (``` or ~~~). It copies only the tables, cells separated by tabs, without the text around them or the alignment row; two tables are separated by an empty line. Rows are read with or without outer pipes; short rows are padded so columns stay in line. In a cell, \| becomes |, tabs and <br> become spaces, and Markdown marks are removed as the reply shows them.
- Requirement detail RD-105: In a copied table, a cell that a spreadsheet would take as a formula, one starting with = or @, or with + or - not followed by a number, gets a leading apostrophe so it stays text. Numbers such as +1, -5, +1,000 and -12.5% are left as they are.
- Entry 1: 部品の画面 `答えの下の Copy・⇧⌘C（SC-050）`
  - 条件: 答えが届き終わったとき。画面に見える文を写す
  - 根拠: `AmateMac/QuickAskView.swift:167`
- Entry 2: 部品の画面 `答えの下の Copy as Table（SC-050）`
  - 条件: 答えに markdown の表があるとき。表だけをタブ区切りで写す
  - 根拠: `AmateMac/QuickAskView.swift:171`
