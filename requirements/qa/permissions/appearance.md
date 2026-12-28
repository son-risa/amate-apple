# Objects × operations × permissions: 見た目の選び（端末の UserDefaults の appearance）

## A-004 見た目の選び（端末の UserDefaults の appearance） × 更新
- Page: https://docs.amate.ai/apple/requirements/#op-A-004
- Type: 更新. Operation: (none). Original name: App appearance. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-046 (設定)
- Note: アカウントのメニューは身元が取れてから出る。設定の画面（SC-046）にも同じ選びがある
- Promises: PRM-132 (RD-132)
- Requirement detail RD-132: The imported colors are applied only while the appearance setting is custom. With system, light, dark or nothing set, no imported palette is applied even when one is kept on the device.
- Entry 1: 部品の画面 `アカウントのメニューの App appearance（SC-006）`
  - 根拠: `upstream/qm-ios/QM/QMApp.swift:283`
- Entry 2: 部品の画面 `設定の Theme（SC-046）`
  - 根拠: `upstream/qm-ios/QM/NativeSettings.swift:119`
- Entry 3: 部品の画面 `設定の Use imported theme（SC-046）`
  - 条件: 取り込んだ配色（ST-009）があるとき
  - 根拠: `upstream/qm-ios/QM/NativeTheme.swift:149`
