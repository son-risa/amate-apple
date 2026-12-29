# Objects × operations × permissions: 取り込んだ配色（端末の UserDefaults の importedTheme）

## A-013 取り込んだ配色（端末の UserDefaults の importedTheme） × 取り込む
- Page: https://docs.amate.ai/apple/requirements/#op-A-013
- Type: 置換. Operation: 取り込む. Original name: Import theme file. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-046 (設定)
- Note: 取り込むと見た目（ST-005）を custom にする
- Promises: PRM-134 (RD-134), PRM-140 (RD-140)
- Requirement detail RD-134: An imported theme is kept on the device and read back on the next start. Removing it deletes it, and a stored value that cannot be read counts as no theme.
- Requirement detail RD-140: A theme file of up to 2 MB is read. A larger file is refused with the message "Choose a theme file smaller than 2 MB."
- Entry 1: 部品の画面 `設定の Import theme file（SC-046）`
  - 条件: 2 MB 以下の iTerm2・VS Code の配色の file
  - 根拠: `upstream/qm-ios/QM/NativeTheme.swift:162`

## A-014 取り込んだ配色（端末の UserDefaults の importedTheme） × 削除
- Page: https://docs.amate.ai/apple/requirements/#op-A-014
- Type: 削除. Operation: (none). Original name: Remove imported theme. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-046 (設定)
- Promises: PRM-134 (RD-134)
- Requirement detail RD-134: An imported theme is kept on the device and read back on the next start. Removing it deletes it, and a stored value that cannot be read counts as no theme.
- Entry 1: 部品の画面 `設定の Remove imported theme（SC-046）`
  - 条件: 取り込んだ配色があるとき。見た目が custom なら system に戻す
  - 根拠: `upstream/qm-ios/QM/NativeTheme.swift:153`
