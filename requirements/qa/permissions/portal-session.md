# Objects × operations × permissions: portal の session（端末の Keychain の項目）

## A-001 portal の session（端末の Keychain の項目） × サインインする
- Page: https://docs.amate.ai/apple/requirements/#op-A-001
- Type: 追加. Operation: サインインする. Original name: Sign in. Via: 尋ねた人
- Permissions: サインイン前の人 可 / サインインした利用者 該当しない / 仕組み 該当しない
- Screens: SC-002 (サインインの画面)
- External systems: X-01 (AMATE portal)
- Note: ブラウザ（ASWebAuthenticationSession）で portal の /auth/desktop を開き、callback の code を /auth/desktop/redeem で session に換えて Keychain に置く。サインインだけは private のブラウザ session で開く（patches/qm-ios/0005-fresh-sign-in.patch）
- Promises: PRM-66 (RD-66), PRM-69 (RD-69), PRM-75 (RD-75)
- Requirement detail RD-66: The portal session is kept only in the Keychain, as one item per workspace address, readable only while the device is unlocked and never carried to another device (WhenUnlockedThisDeviceOnly). It is not written to UserDefaults or to files.
- Requirement detail RD-69: Sign-in opens the workspace's sign-in page in a private browser session, so after signing out a passkey is asked for again instead of the browser's earlier sign-in being reused. The app takes the answer only from qm-desktop://auth/callback with exactly one state equal to the one it sent and exactly one non-empty code, and turns the code into a session with its own PKCE verifier (S256).
- Requirement detail RD-75: The app registers the qm and qm-desktop URL schemes only to receive the answer of a sign-in or a connection it started itself in the browser sheet. A link with these schemes opened from elsewhere is not acted on, and the app declares no universal links.
- Entry 1: 部品の画面 `サインインの画面の Sign in（SC-002）`
  - 条件: workspace の origin が決まっているとき
  - 根拠: `upstream/qm-ios/QM/Theme.swift:200`

## A-002 portal の session（端末の Keychain の項目） × サインアウトする
- Page: https://docs.amate.ai/apple/requirements/#op-A-002
- Type: 削除. Operation: サインアウトする. Original name: Sign out. Via: 尋ねた人
- Permissions: サインイン前の人 該当しない / サインインした利用者 可 / 仕組み 条件つき
- External systems: X-01 (AMATE portal)
- Note: push の端末の登録を外し（/api/push/device）、その account の下書きを消し、Keychain の項目を消して状態を戻す
- Promises: PRM-67 (RD-67), PRM-68 (RD-68)
- Requirement detail RD-67: When AMATE answers any request with 401, the app signs out at once: it drops the session, deletes it from the Keychain and goes back to the signed-out start. The only exception is the request that turns a sign-in code into a session.
- Requirement detail RD-68: Signing out asks AMATE to forget this device's notification token, deletes the account's drafts and saved attachments on the device, and deletes the session from the Keychain. Changing the workspace keeps the earlier workspace's sign-in and drafts on the device and only asks that workspace to forget this device's notification token. The earlier workspace is signed out in the same way as above from the list of signed-in workspaces.
- Entry 1: 部品の画面 `アカウントのメニューの Sign out（SC-005）の確かめの dialog`
  - Permissions: サインイン前の人 該当しない / サインインした利用者 可 / 仕組み 該当しない
  - 根拠: `upstream/qm-ios/QM/QMApp.swift:162`
- Entry 2: 内部のきっかけ `AMATE の答えが 401 のとき`
  - Permissions: サインイン前の人 該当しない / サインインした利用者 該当しない / 仕組み 条件つき
  - 条件: どの要求でも、答えの status が 401 のとき
  - 根拠: `upstream/qm-ios/QM/APIClient.swift:281`
