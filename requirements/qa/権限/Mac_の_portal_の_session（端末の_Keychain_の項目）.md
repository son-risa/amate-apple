# 物×処理×権限: Mac の portal の session（端末の Keychain の項目）

## A-020 Mac の portal の session（端末の Keychain の項目） × サインインする
- 型: 追加。処理: サインインする。元の名: Sign In to AMATE…。経由: 尋ねた人
- 権限: サインイン前の人 可／サインインした利用者 該当しない／仕組み 該当しない
- 画面: SC-048（メニューバーのメニューと入力欄のキーの選び（Mac の根））、SC-049（開き直しの窓）
- 注: iOS と同じく、ブラウザで portal の /auth/desktop を開いて session を受ける（A-001 と同じ上流の file を使う）
- 約束: PRM-86（RD-86）
- 要件詳細 RD-86: Mac では、アプリはメニューバーに常駐し、Dock には出ない。メニューには、サインインしている人の名と、入力欄を開く・サインアウト・終了を出す
- 入口 1: 部品の画面 `メニューの Sign In to AMATE…（SC-048）`
  - 条件: session が無いとき
  - 根拠: `AmateMac/AmateMacApp.swift:61`
- 入口 2: 部品の画面 `開き直しの窓の Sign In to AMATE…（SC-049）`
  - 条件: session が無いとき
  - 根拠: `AmateMac/WelcomeView.swift:76`

## A-021 Mac の portal の session（端末の Keychain の項目） × サインアウトする
- 型: 削除。処理: サインアウトする。元の名: Sign Out of AMATE。経由: 尋ねた人
- 権限: サインイン前の人 該当しない／サインインした利用者 可／仕組み 該当しない
- 画面: SC-048（メニューバーのメニューと入力欄のキーの選び（Mac の根））
- 約束: なし
- 入口 1: 部品の画面 `メニューの Sign Out of AMATE（SC-048）`
  - 条件: サインインしているとき
  - 根拠: `AmateMac/AmateMacApp.swift:66`
