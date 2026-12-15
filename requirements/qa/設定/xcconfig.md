# 設定: xcconfig

## ST-001 xcconfig:QM_BASE_URL
- 置き場: 設定 file。範囲: 配備全体。変えられる人: 運用者（build して配る人）。変え方: 無し（Configuration.xcconfig を直して build し直す）。種類: infra
- 既定: https://app.amate.ai
- 効き方: 端末に workspace の origin が無いときに、アプリが AMATE の portal として呼ぶ origin。Info.plist の QMBaseURL に入る
- 効き先: ③つなぎ先（確か）
- 読む所: `upstream/qm-ios/QM/AppModel.swift:53`
- 約束: なし
