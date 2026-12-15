# 物×処理×権限: portal の session（端末の Keychain の項目）

## A-001 portal の session（端末の Keychain の項目） × サインインする
- 型: 追加。処理: サインインする。元の名: Sign in。経由: 尋ねた人
- 権限: サインイン前の人 可／サインインした利用者 該当しない／仕組み 該当しない
- 画面: SC-002（サインインの画面）
- 外部システム: X-01（AMATE portal）
- 注: ブラウザ（ASWebAuthenticationSession）で portal の /auth/desktop を開き、callback の code を /auth/desktop/redeem で session に換えて Keychain に置く。サインインだけは private のブラウザ session で開く（patches/qm-ios/0005-fresh-sign-in.patch）
- 約束: PRM-66（RD-66）、PRM-69（RD-69）、PRM-75（RD-75）
- 要件詳細 RD-66: portal の session は Keychain にだけ置く。workspace の address ごとに 1 つの項目にし、端末の鍵が開いている間だけ読め、ほかの端末へは移らない（WhenUnlockedThisDeviceOnly）。UserDefaults や file には書かない
- 要件詳細 RD-69: サインインは、workspace のサインインの頁を private のブラウザの session で開く。サインアウトの後は、ブラウザの前のサインインを使い回さず、passkey をもう一度求める。答えは qm-desktop://auth/callback からだけ受け、state が送ったものと等しくちょうど 1 つ、code が空でなくちょうど 1 つのときだけ、自分の PKCE の verifier（S256）で code を session に換える
- 要件詳細 RD-75: アプリが qm と qm-desktop の URL scheme を持つのは、自分がブラウザの sheet で始めたサインインと接続の答えを受けるためだけ。ほかから開かれたこれらの scheme の link では何もしない。universal link は持たない
- 入口 1: 部品の画面 `サインインの画面の Sign in（SC-002）`
  - 条件: workspace の origin が決まっているとき
  - 根拠: `upstream/qm-ios/QM/Theme.swift:200`

## A-002 portal の session（端末の Keychain の項目） × サインアウトする
- 型: 削除。処理: サインアウトする。元の名: Sign out。経由: 尋ねた人
- 権限: サインイン前の人 該当しない／サインインした利用者 可／仕組み 条件つき
- 外部システム: X-01（AMATE portal）
- 注: push の端末の登録を外し（/api/push/device）、その account の下書きを消し、Keychain の項目を消して状態を戻す
- 約束: PRM-67（RD-67）、PRM-68（RD-68）
- 要件詳細 RD-67: AMATE がどの要求に 401 を返しても、アプリはすぐサインアウトする。session を捨てて Keychain から消し、サインインしていない初めの状態に戻る。例外は、サインインの code を session に換える要求だけ
- 要件詳細 RD-68: サインアウトでは、この端末の通知の token を忘れるよう AMATE に頼み、端末にある その account の下書きと保存した添付を消し、Keychain から session を消す。workspace を変えるときも同じようにサインアウトする
- 入口 1: 部品の画面 `アカウントのメニューの Sign out（SC-005）の確かめの dialog`
  - 権限: サインイン前の人 該当しない／サインインした利用者 可／仕組み 該当しない
  - 根拠: `upstream/qm-ios/QM/QMApp.swift:162`
- 入口 2: 内部のきっかけ `AMATE の答えが 401 のとき`
  - 権限: サインイン前の人 該当しない／サインインした利用者 該当しない／仕組み 条件つき
  - 条件: どの要求でも、答えの status が 401 のとき
  - 根拠: `upstream/qm-ios/QM/APIClient.swift:281`
