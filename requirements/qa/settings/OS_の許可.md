# Settings: OS_の許可

## ST-011 OS の許可:通知
- Page: https://docs.amate.ai/apple/requirements/#st-ST-011
- Stored in: 端末（OS の許可）. Scope: 端末. Who can change it: 本人. How to change it: A-016（初めの 1 回）。後は iOS の設定で変える. Kind: user
- Default: 未決（初めて尋ねるまで）
- Effect: AMATE の通知を受けるか。許さなければ端末の token を AMATE に登録せず、通知は届かない
- Applies to: ②結果 (確か)
- Read at: `upstream/qm-ios/QM/PushNotifications.swift:56`
- Promises: none

## ST-012 OS の許可:マイク
- Page: https://docs.amate.ai/apple/requirements/#st-ST-012
- Stored in: 端末（OS の許可）. Scope: 端末. Who can change it: サインインした利用者. How to change it: 無し（初めの 1 回はアプリが尋ねる。後は iOS の設定で変える）. Kind: user
- Default: 未決（初めて尋ねるまで）
- Effect: 音声入力（A-017）と声の通話（A-019）で録音してよいか。断ると始めず、iOS の設定を開く案内を出す
- Applies to: ①入口 (確か)
- Effect on entries: 音声入力・声の通話を始めるとき. Before -> after: 許す: 録音を始める → 断る: 始めず、iOS の設定を開く案内を出す. Source: `upstream/qm-ios/QM/NativeDictation.swift:237`
- Read at: `upstream/qm-ios/QM/NativeDictation.swift:199`
- Promises: PRM-84 (RD-84)
- Requirement detail RD-84: The app asks for the microphone and the camera with a sentence in English and Japanese saying what it uses them for. The microphone sentence says that dictation recordings go to the workspace and are turned into text by OpenAI, and that live voice audio is sent while connected.

## ST-013 OS の許可:カメラ
- Page: https://docs.amate.ai/apple/requirements/#st-ST-013
- Stored in: 端末（OS の許可）. Scope: 端末. Who can change it: サインインした利用者. How to change it: 無し（初めの 1 回は OS が尋ねる。後は iOS の設定で変える）. Kind: user
- Default: 未決（初めて尋ねるまで）
- Effect: 添付をカメラで撮れるか（A-011）。判定は OS がする
- Applies to: ①入口 (見込み)
- Effect on entries: 添付をカメラで撮るとき. Before -> after: 許す: 撮れる → 断る: OS が撮らせない（アプリは確かめない）. Source: `upstream/qm-ios/QM/UploadAttachment.swift:360`
- Read at: `upstream/qm-ios/QM/UploadAttachment.swift:446`
- Promises: PRM-84 (RD-84)
- Requirement detail RD-84: The app asks for the microphone and the camera with a sentence in English and Japanese saying what it uses them for. The microphone sentence says that dictation recordings go to the workspace and are turned into text by OpenAI, and that live voice audio is sent while connected.
