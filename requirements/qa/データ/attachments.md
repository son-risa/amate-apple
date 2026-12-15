# データモデル: D-003 attachments

- 種類: 端末の持ち物（file）。欄の数: 0。主キー: 無し
- 形: `attachments: Application Support/QMAttachments/。送る前の添付`
- 読み書きする操作（確か）: A-002（portal の session（端末の Keychain の項目） / サインアウトする）、A-011（添付（端末の file・D-003） / 追加）、A-012（添付（端末の file・D-003） / 削除）
- 約束: PRM-68（RD-68）、PRM-73（RD-73）
- 要件詳細 RD-68: サインアウトでは、この端末の通知の token を忘れるよう AMATE に頼み、端末にある その account の下書きと保存した添付を消し、Keychain から session を消す。workspace を変えるときも同じようにサインアウトする
- 要件詳細 RD-73: 送る前の添付は account ごとに、完全な file の保護を付けて保存し、端末の backup から外す。サインインしている account が変わったら、どの下書きも指していない添付を消す
