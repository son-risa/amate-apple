# 設定: project.yml

## ST-002 project.yml:APS_ENVIRONMENT
- 置き場: 設定 file。範囲: 配備全体。変えられる人: 運用者（build して配る人）。変え方: 無し（project.yml を直して build し直す）。種類: infra
- 既定: Debug は development、Release は production
- 効き方: APNs の環境。entitlements の aps-environment と Info.plist の QMAPSEnvironment に入り、端末の登録のときに AMATE へ送る
- 効き先: ③つなぎ先（確か）
- 読む所: `upstream/qm-ios/QM/PushNotifications.swift:70`
- 約束: なし
