# Objects × operations × permissions: Mac の portal の session（端末の Keychain の項目）

## A-020 Mac の portal の session（端末の Keychain の項目） × サインインする
- Page: https://docs.amate.ai/apple/requirements/#op-A-020
- Type: 追加. Operation: サインインする. Original name: Sign In to AMATE…. Via: 尋ねた人
- Permissions: サインイン前の人 可 / サインインした利用者 該当しない / 仕組み 該当しない
- Screens: SC-048 (メニューバーのメニューと入力欄のキーの選び（Mac の根）), SC-049 (開き直しの窓)
- Note: iOS と同じく、ブラウザで portal の /auth/desktop を開いて session を受ける（A-001 と同じ上流の file を使う）
- Promises: PRM-86 (RD-86), PRM-94 (RD-94), PRM-141 (RD-141)
- Requirement detail RD-86: On Mac, the app lives in the menu bar and has no Dock icon. Its menu shows the signed-in name and lets the person open the request panel, sign out and quit.
- Requirement detail RD-94: Signing in from the welcome window opens the browser; the sign-in code it returns is redeemed for the portal_session cookie, which is kept in the Keychain, and the menu then shows the person's display name, or the user id when there is none. Cancelling the browser returns to signed out without an error; a browser failure shows its error. Started without a saved session, the app stays signed out and asks the server nothing.
- Requirement detail RD-141: On the Mac, the portal session and the list of signed-in workspaces are saved in and read from the data protection keychain, not the file-based keychain.
- Entry 1: 部品の画面 `メニューの Sign In to AMATE…（SC-048）`
  - 条件: session が無いとき
  - 根拠: `AmateMac/AmateMacApp.swift:61`
- Entry 2: 部品の画面 `開き直しの窓の Sign In to AMATE…（SC-049）`
  - 条件: session が無いとき
  - 根拠: `AmateMac/WelcomeView.swift:76`

## A-021 Mac の portal の session（端末の Keychain の項目） × サインアウトする
- Page: https://docs.amate.ai/apple/requirements/#op-A-021
- Type: 削除. Operation: サインアウトする. Original name: Sign Out of AMATE. Via: 尋ねた人
- Permissions: サインイン前の人 該当しない / サインインした利用者 可 / 仕組み 該当しない
- Screens: SC-048 (メニューバーのメニューと入力欄のキーの選び（Mac の根）)
- Promises: PRM-95 (RD-95), PRM-141 (RD-141)
- Requirement detail RD-95: A 401 from /me or from the reply stream signs the person out and deletes the session from the Keychain. Sign Out drops the session the same way and forgets the open quick conversation, so the next request starts a new one.
- Requirement detail RD-141: On the Mac, the portal session and the list of signed-in workspaces are saved in and read from the data protection keychain, not the file-based keychain.
- Entry 1: 部品の画面 `メニューの Sign Out of AMATE（SC-048）`
  - 条件: サインインしているとき
  - 根拠: `AmateMac/AmateMacApp.swift:66`
