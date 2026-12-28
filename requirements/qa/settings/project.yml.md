# Settings: project.yml

## ST-002 project.yml:APS_ENVIRONMENT
- Page: https://docs.amate.ai/apple/requirements/#st-ST-002
- Stored in: 設定 file. Scope: 配備全体. Who can change it: 運用者（build して配る人）. How to change it: 無し（project.yml を直して build し直す）. Kind: infra
- Default: Debug は development、Release は production
- Effect: APNs の環境。entitlements の aps-environment と Info.plist の QMAPSEnvironment に入り、端末の登録のときに AMATE へ送る
- Applies to: ③つなぎ先 (確か)
- Read at: `upstream/qm-ios/QM/PushNotifications.swift:70`
- Promises: PRM-137 (RD-137)
- Requirement detail RD-137: A Debug build registers the device for the APNs development environment and a Release build for production. The environment is sent with the device token when the app registers for notices.
