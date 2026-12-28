# Settings: xcconfig

## ST-001 xcconfig:QM_BASE_URL
- Page: https://docs.amate.ai/apple/requirements/#st-ST-001
- Stored in: 設定 file. Scope: 配備全体. Who can change it: 運用者（build して配る人）. How to change it: 無し（Configuration.xcconfig を直して build し直す）. Kind: infra
- Default: https://app.amate.ai
- Effect: 端末に workspace の origin が無いときに、アプリが AMATE の portal として呼ぶ origin。Info.plist の QMBaseURL に入る
- Applies to: ③つなぎ先 (確か)
- Read at: `upstream/qm-ios/QM/AppModel.swift:56`
- Promises: PRM-131 (RD-131)
- Requirement detail RD-131: When the device holds no workspace address of its own, AMATE calls https://app.amate.ai, the address the build setting gives. An address the person chose is used instead.
