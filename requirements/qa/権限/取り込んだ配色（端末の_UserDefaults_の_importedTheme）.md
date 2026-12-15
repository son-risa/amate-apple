# 物×処理×権限: 取り込んだ配色（端末の UserDefaults の importedTheme）

## A-013 取り込んだ配色（端末の UserDefaults の importedTheme） × 取り込む
- 型: 置換。処理: 取り込む。元の名: Import theme file。経由: 尋ねた人
- 権限: サインイン前の人 口無し／サインインした利用者 可／仕組み 該当しない
- 画面: SC-046（設定）
- 注: 取り込むと見た目（ST-005）を custom にする
- 約束: なし
- 入口 1: 部品の画面 `設定の Import theme file（SC-046）`
  - 条件: 2 MB 以下の iTerm2・VS Code の配色の file
  - 根拠: `upstream/qm-ios/QM/NativeTheme.swift:162`

## A-014 取り込んだ配色（端末の UserDefaults の importedTheme） × 削除
- 型: 削除。処理: （無し）。元の名: Remove imported theme。経由: 尋ねた人
- 権限: サインイン前の人 口無し／サインインした利用者 可／仕組み 該当しない
- 画面: SC-046（設定）
- 約束: なし
- 入口 1: 部品の画面 `設定の Remove imported theme（SC-046）`
  - 条件: 取り込んだ配色があるとき。見た目が custom なら system に戻す
  - 根拠: `upstream/qm-ios/QM/NativeTheme.swift:153`
