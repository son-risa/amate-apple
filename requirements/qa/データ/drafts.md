# データモデル: D-002 drafts

- 種類: 端末の持ち物（file）。欄の数: 0。主キー: 無し
- 形: `drafts: Application Support/Drafts/<sha256(origin+user)>/<sha256(thread)>.json。文・inbox の下書き・runtime の選択`
- 読み書きする操作（確か）: A-002（portal の session（端末の Keychain の項目） / サインアウトする）、A-008（下書き（端末の file・D-002） / 更新）、A-009（下書き（端末の file・D-002） / 一覧）、A-010（下書き（端末の file・D-002） / 取得）
- 約束: PRM-68（RD-68）、PRM-72（RD-72）
- 要件詳細 RD-68: サインアウトでは、この端末の通知の token を忘れるよう AMATE に頼み、端末にある その account の下書きと保存した添付を消し、Keychain から session を消す。workspace を変えるときも同じようにサインアウトする
- 要件詳細 RD-72: 下書きは account ごとに、完全な file の保護（端末の鍵が閉まっている間は読めない）を付けて保存し、その folder を端末の backup から外す。読めない下書きは脇へ移し、上書きしない
