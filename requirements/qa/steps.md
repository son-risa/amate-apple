# Steps (to make something possible, who does what, in order)

## T-01 iPhone で AMATE にサインインする
- Page: https://docs.amate.ai/apple/requirements/#tj-T-01
- Checked: 無し（手順として本番では通していない）
- Source: 2026-12-07 に main 9e44e08 のコードを読んで組んだ
- T-01-1 (本人の準備, サインイン前の人): TestFlight で amate を入れて開く (SC-001)
- T-01-2 (物×処理, サインイン前の人): サインインの画面で Sign in を押し、ブラウザで passkey を使う (A-001, SC-002, X-01, X-02, D-001)

## T-02 取り込んだ配色でアプリを見る
- Page: https://docs.amate.ai/apple/requirements/#tj-T-02
- Checked: 無し（手順として本番では通していない）
- Source: 2026-12-07 に main 6081ee0 のコードを読んで組んだ
- Needed first: T-01
- T-02-1 (本人の準備, サインインした利用者): iTerm2 か VS Code の配色の file（2 MB 以下）を端末の Files に置く
- T-02-2 (物×処理, サインインした利用者): More の設定のタイルを開き、Import theme file で配色の file を選ぶ (A-013, SC-016, SC-017, SC-033, SC-046, ST-009)
- T-02-3 (物×処理, サインインした利用者): 見た目が取り込んだ配色に変わったことを見る。戻すときは Theme で System を選ぶ (A-004, SC-046, ST-005)

## T-03 声で入力して会話に送る
- Page: https://docs.amate.ai/apple/requirements/#tj-T-03
- Checked: 無し（手順として本番では通していない）
- Source: 2026-12-07 に main 6081ee0 のコードを読んで組んだ
- Needed first: T-01
- T-03-1 (物×処理, サインインした利用者): 会話の入力欄のマイクを押す。初めてならマイクの許可を許す (A-017, SC-011, ST-012, X-01, D-004)
- T-03-2 (物×処理, サインインした利用者): 録り終えたら、入力欄に入った文を直す（下書きとして端末に残る） (A-008, SC-011, D-002)
