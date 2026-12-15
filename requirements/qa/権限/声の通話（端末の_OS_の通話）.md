# 物×処理×権限: 声の通話（端末の OS の通話）

## A-019 声の通話（端末の OS の通話） × 話す
- 型: 追加。処理: 話す。元の名: Talk to QM。経由: 尋ねた人
- 権限: サインイン前の人 口無し／サインインした利用者 可／仕組み 該当しない
- 画面: SC-047（Talk to QM（声の通話））
- 外部システム: X-01（AMATE portal）、X-04（OpenAI（声の通話））
- 注: 通話は OS の通話（CallKit）として出す。通話の名は patches/qm-ios/0006-call-handle.patch で AMATE にする。声は OpenAI（X-04）へ直接つなぎ、その答えの SDP は AMATE が渡す（/api/voice/sessions）
- 約束: PRM-79（RD-79）、PRM-85（RD-85）
- 要件詳細 RD-79: 声の通話では、マイクの音を端末から WebRTC で直接 OpenAI へ送る。アプリは OpenAI の鍵を持たず、つなぐための申し出と答えは AMATE が受け渡す（/api/voice/sessions）
- 要件詳細 RD-85: アプリが申告する background の動きは audio と voip だけ。声の通話を、アプリが裏にある間も CallKit の通話として続けるのに要る
- 入口 1: 部品の画面 `Talk to QM の画面（SC-047）`
  - 条件: マイクの許可（ST-012）があり、AMATE の声の設定が使えるとき
  - 根拠: `upstream/qm-ios/QM/NativeVoice.swift:1031`
  - 効く設定: ST-012（OS の許可:マイク）
