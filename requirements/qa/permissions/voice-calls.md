# Objects × operations × permissions: 声の通話（端末の OS の通話）

## A-019 声の通話（端末の OS の通話） × 話す
- Page: https://docs.amate.ai/apple/requirements/#op-A-019
- Type: 追加. Operation: 話す. Original name: Talk to QM. Via: 尋ねた人
- Permissions: サインイン前の人 口無し / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-047 (Talk to QM（声の通話）)
- External systems: X-01 (AMATE portal), X-04 (OpenAI（声の通話）)
- Note: 通話は OS の通話（CallKit）として出す。通話の名は patches/qm-ios/0006-call-handle.patch で AMATE にする。声は OpenAI（X-04）へ直接つなぎ、その答えの SDP は AMATE が渡す（/api/voice/sessions）
- Promises: PRM-79 (RD-79), PRM-85 (RD-85)
- Requirement detail RD-79: A live voice call sends the microphone audio from the device straight to OpenAI over WebRTC. The app holds no OpenAI key: AMATE passes on the connection offer and answer (/api/voice/sessions).
- Requirement detail RD-85: The app declares background modes only for audio and voip, which a live voice call needs to keep running as a CallKit call while the app is in the background.
- Entry 1: 部品の画面 `Talk to QM の画面（SC-047）`
  - 条件: マイクの許可（ST-012）があり、AMATE の声の設定が使えるとき
  - 根拠: `upstream/qm-ios/QM/NativeVoice.swift:1023`
  - Settings that apply: ST-012 (OS の許可:マイク)
