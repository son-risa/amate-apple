# Settings: other

## ST-003 build の構成（Debug・Release）
- Page: https://docs.amate.ai/apple/requirements/#st-ST-003
- Stored in: 設定 file. Scope: 配備全体. Who can change it: 運用者（build して配る人）. How to change it: 無し（build の構成を選んで build し直す）. Kind: infra
- Default: TestFlight は Release
- Effect: Debug の build だけが、workspace に http の localhost と私設の address を受ける。Release は https だけ
- Applies to: ①入口 (確か)
- Effect on entries: workspace の origin を受けるとき. Before -> after: Release: https だけ → Debug: http の localhost・私設の address も受ける. Source: `upstream/qm-ios/QM/AppModel.swift:120`
- Read at: `upstream/qm-ios/QM/AppModel.swift:126`
- Promises: none

## ST-007 アプリの言語
- Page: https://docs.amate.ai/apple/requirements/#st-ST-007
- Stored in: 端末（OS の設定）. Scope: 端末. Who can change it: 本人. How to change it: 無し（iOS の設定でアプリの言語を変える）. Kind: user
- Default: 端末の言語の順で、アプリが持つ en・ja から選ぶ
- Effect: 画面の言葉と、AMATE へのすべての要求の Accept-Language
- Applies to: ②結果 (確か)
- Read at: `patches/qm-ios/0009-accept-language.patch:19`
- Promises: PRM-64 (RD-64)
- Requirement detail RD-64: Every request to AMATE carries Accept-Language in the language the app itself runs in, chosen from the app's languages (English and Japanese) in the order of the person's preferences.
