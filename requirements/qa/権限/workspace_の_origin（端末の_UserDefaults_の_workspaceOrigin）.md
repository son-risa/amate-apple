# 物×処理×権限: workspace の origin（端末の UserDefaults の workspaceOrigin）

## A-003 workspace の origin（端末の UserDefaults の workspaceOrigin） × workspace を変える
- 型: 置換。処理: workspace を変える。元の名: Change workspace。経由: 尋ねた人
- 権限: サインイン前の人 可／サインインした利用者 可／仕組み 該当しない
- 画面: SC-008（workspace を変える画面）
- 注: 今と違う origin なら先にサインアウトする（A-002 と同じ処理）
- 約束: PRM-81（RD-81）
- 要件詳細 RD-81: workspace の address は、道・user 名・password・query・fragment の無い HTTPS の origin でなければならない。HTTP は開発用の build でだけ、手元と私設の network の host に限って受ける
- 入口 1: 部品の画面 `workspace を変える画面（SC-008）`
  - 条件: https の origin（path・query・利用者の名を持たない）。Debug の build では http の localhost と私設の address も受ける（ST-003）
  - 根拠: `upstream/qm-ios/QM/WorkspacePicker.swift:125`
  - 効く設定: ST-003（build の構成（Debug・Release））
