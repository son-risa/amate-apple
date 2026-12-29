<!-- source: README.md@47412c7c05a2 -->
# amate（iPhone・Mac）の要件 7 覧

amate の要件を 7 つの一覧（物×処理×権限・画面・設定項目・外部システム・外部の物×処理・データモデル・手順）にしたデータです。amate-apple の main のコードを読んで書きました（初めは 9e44e08、広げたのは 6081ee0）。いまは次の範囲だけを行にしています。

- 殻（`Amate/`）とパッチ（`patches/qm-ios/`）が触る範囲と、サインイン・サインアウト・workspace の切り替え・通知
- UI 試験の巡回（`AmateUITests/AmateScreensUITests.swift`）が開く画面: 会話一覧・会話・新しい会話・検索・アカウントのメニュー・More とその 13 のタイル。その画面から端末の中の物（下書き・添付・一時 file・UserDefaults・OS の許可・OS の通話）を読む・変える操作
- Mac のアプリ（`AmateMac/`）のメニューバー・開き直しの窓・一言で頼む入力欄と、その画面から端末の中の物（Keychain の session・クリップボードの画像・引き込んだ画像・選んだ文字・クリップボードへ写す答え・本人が選んだ窓か画面の写し・UserDefaults）を読む・変える操作

タイルの先の画面（詳細・作る・編むなど）は、まだ行にしていません。

## file

- `data/rows.json`: 物×処理×権限（ROWS）。端末の中の物を読む・変える操作だけを行にする。AMATE の portal に出す要求は外部の物×処理の行にする
- `data/screens.json`: 画面一覧（SCREENS）
- `data/settings.json`: 設定項目（ST・SCL・GN・GATE）。置き場は設定 file（`Configuration.xcconfig`・`project.yml`）と端末（UserDefaults・OS の設定・OS の許可・起動の引数）
- `data/external.json`: 外部システム（XS）・一覧に載らない出口（XO）・外と話さない部品（parts）
- `data/xops-manual.json`: 外部の物×処理のうち手で書く所。全部の行に共通の値（`common`）と、道ごとの例外（`rows`。`a_ops` で操作に結ぶ）
- `data/routes-extra.json`: 変数に足して組む道。コードの literal からは拾えないので、道と呼ぶ所の目印を手で書く
- `data/dmodel.json`: データモデル（DMR・DMOP）。アプリは DB を持たないので、端末の持ち物（Keychain・file・一時 file）を行にする。UserDefaults と OS の許可は設定項目に置く
- `data/steps.json`: 手順（TJ）
- `data/config.json`: 権限の列（サインイン前の人・サインインした利用者・仕組み）と頁の文
- `data/details.json`: 要件詳細（RD）。7 覧の行を細かく分けた、守るべき振る舞いの文を英語（`en`）と日本語（`ja`）で持つ。`from` は 7 覧の行の id。番号は RD-62 から振り、使い回さない
- `data/nonfunctional.json`: 非機能要件リスト（NF）。7 覧の行にならない要件（言語・対応する端末・CI で守る決まり・OS への申告）を置く。`ipa` は IPA の非機能要求グレード 2018 の項番、`verify` は確かめ方（CI の job か手）、`links` は結ぶ 7 覧の行と要件詳細
- `index.html`: 7 覧の頁。下の「作り直しと確かめ」で作る（手で直さない）
- `lists.ts`: 6 つの file を、頁を作る台本に渡す 1 つの JSON にまとめる。出力は commit しない
- `details.ts`・`nonfunctional.ts`: サイトに写すときに、頁に要件詳細と非機能要件の切り替えを足す
- `routes.md`・`data/xops.json`: `routes.ts` が作る（手で直さない）
- `data/upstream-routes.json`: `routes.md` の道を、AMATE の道の表（son-risa/amate の `deploy/layers/amate/six-lists/links/route-promises.json`）から、それを支える AMATE の約束とともに写したもの。写した AMATE の commit も持つ。`upstream.ts` が作る（`node site/requirements/upstream.ts <route-promises.json> <amate の commit>`。手で直さない）。req-tools の `links.ts` が `upstream` として読み、AMATE の約束が支える道は、このアプリの穴ではなく AMATE の約束として数える。新しい AMATE を取り込んだら写し直す

## 在処は目印から作る

7 覧の元の file の在処の欄（`at`・`file`・`e`・`reader`）は手で書きません。横に目印（`<欄>_mark`。`{ "file": 根からの道, "find": その file にちょうど 1 回在る文字列 }`。`find` が複数行のときは `pick` で在処にする行（`find` の中の何行目か）を指せる。無ければ `find` の行すべて）を書き、`places.ts` が `file:行` に直します。

在処は commit された上流の写し（`upstream/qm-ios/QM/`）・`Amate/`・`patches/` などの行を指します。パッチは build のときに上流の写しへ当てるので、パッチが変える（消す・置き換える）上流の行を指すと、build されるコードと在処がずれます。`places.ts` は次のときに止まります。

- `find` が file の中にちょうど 1 回でない、`pick` が `find` の行の外
- 在処がパッチの変える上流の行に当たる。パッチが足した行を指したいときは、`patches/qm-ios/*.patch` の行を在処にする

パッチが変える行は、上流の写しにパッチを順に当て、当てる前と後の差の古い側の行として集めます（`lib.ts`）。足すだけの所の前後の行は変わらないので止めません。

## 経路の目録と外部の物×処理

`routes.ts` は、上流の写しと `Amate/` の Swift から、AMATE の portal に出す要求の道（`api/`・`auth/` で始まる文字列と、fetch などの最初の引数）を拾います。文字列の補間は `:id` に直し、`条件 ? "a" : "b"` は 2 本にします。`data/routes-extra.json` の道を足し、その `replaced` に書いた literal（`mutate(action)` のように末尾が変数で、組む道を `extra` に書き分けた物）を外して `routes.md` の目録を書き、目録の道ごとに外部の物×処理の行を 1 本ずつ作って `data/xops.json` に書きます。method はコードから決めきれないので、目録の鍵は道だけです。共通の値は `XOR_COMMON` に 1 回だけ書きます。`OPEXT`（操作 → 外部システム）と `XS_PARENTS`（外部システム → 操作）は `a_ops` から導きます。

## 作り直しと確かめ

データを直したら、repo の根で次を順に流します。

```sh
node site/requirements/places.ts
node site/requirements/routes.ts
node site/requirements/check.ts
node site/requirements/lists.ts /tmp/lists.json
node <req-tools>/build.ts --config site/requirements/data/config.json --lists /tmp/lists.json --steps site/requirements/data/steps.json --out site/requirements
node <req-tools>/qa/generate.ts --data site/requirements/data --ledger .vicara/ledger --lists /tmp/lists.json --out requirements/qa --repo son-risa/amate-apple
node <req-tools>/facts.ts --config <req-tools>/systems/amate-apple/links.json --root . --ledger .vicara/ledger --repo son-risa/amate-apple --out requirements/facts.json
```

最後の行は、問いに答えるスキル（QA の資料）を repo の根の `requirements/qa/` に作り直します。台本は公開の son-risa/req-tools に在り、`<req-tools>` はその置き場です。版は CI（`.github/workflows/requirements.yml`）が固定している commit に合わせます。`--lists` の file は木の外に置きます（`source.json` は木の外の file を「--lists の何番目か」で書くので、手元と CI で同じになる）。7 覧と台帳（`.vicara/ledger/`）を変えた PR で流し、CI が `--check` で照らします。`requirements/qa/manual/` は人が書く場所で、台本は触りません（いまは置いていません。置くなら `manual/rules.md` に英語で書くと、amate-apple だけの答え方の決めとして SKILL.md に入ります）。`data/config.json` の `page` は公開の頁の URL で、資料の各 ID に頁の行へのリンクが付きます。

facts の行は `requirements/facts.json` を作り直します。約束・試験・変異の的・覧ごとの行の数と、約束ごとの文です。ホーム（docs.amate.ai）は 7 覧の代わりにこの file を読みます。commit も日付も入れないので、変わるのは 7 覧・要件詳細・非機能要件リスト・台帳を変えたときだけです。QA の資料と同じ PR で流し、CI が `--check` で照らします。

頁の台本 `build.ts`（雛形は `page.html`）は公開の son-risa/req-tools に在り、`<req-tools>` はその置き場です。頁も QA の資料も、CI が固定している req-tools の commit（いまは 2c87e93）1 つで作ります。版を分けると、QA の資料の `source.json` に書く道具の hash が CI と違い、CI が赤になります。台本は頁を作る前に手順を 6 覧に照らし、段の誰が変えない設定を段が名指すと止まります（段の誰と設定の行の `who` は、権限の列の名で揃えます）。

CI（`.github/workflows/requirements.yml`）は `routes.ts --check`・`places.ts --check`・`check.ts` と、固定した req-tools の `qa/generate.ts --check`・`facts.ts --check`・`pages.ts` を流し、どれかが 1 で終わったら赤にします。`pages.ts` は `site/doc-sources.json`（`site/en`・`site/ja` の頁ごとに、頁が説明するコードの道を書いた対応表）を読みます。CI は対応表がすべての頁を載せ、実在する道だけを書いているかを見るだけです。頁を最後に直した後か見直した後に、その道への commit がある頁は、son-risa/req-tools の毎日の仕事が issue に出します。頁をコードと照らして直すところが無ければ、その頁の `reviewed` をそのときの commit の sha にします。`--check` は書き出さずに、今の file と作り直した結果が同じかだけを見ます。

PR では、CI が req-tools の `drift.ts --pr` も `.vicara/follow.json` の設定で流します。変えたコードのうち、変異の的で結んだ約束が同じ PR で変わっていない file を並べます。1 つでもあれば赤になります。動きが変わらない直しなら、commit 文に `No-Change: <file の道>: <10 字以上の理由>` と書きます。

`check.ts` は次を確かめます。

- `routes.md` の道が外部の物×処理の `routes` にちょうど 1 回ずつ在る
- 権限のマスが列の数（3 個）だけあり、値が決めた語の中にある
- 7 覧の id の結び（画面 → 操作・画面、メニューの行き先、設定の名、`GATE`・`GN`・`SCL`、外部の物×処理 → 外部システム・操作、`OPEXT`、表の `DMOP`）がすべて実在する
- 手順の段の誰が権限の列の名にあり、段の結びが実在する
- 要件詳細の id が RD-62 以上で重ならず、英日の文が揃い、`from` が 1 つ以上あってすべて 7 覧の行に在る
- 非機能要件の id・種類・英日の文・IPA の項番の形、確かめ方の file と job が在ること、結びが 7 覧の行か要件詳細に在り自分を指さないこと
- 在処の欄の横に目印が在る

## サイトの頁

紹介サイトへは、`site/build.sh` が Zensical の build の後に `index.html` を `site/public/requirements/index.html` へ写します。写すときに `details.ts` が要件詳細を「要件詳細」の、`nonfunctional.ts` が非機能要件リストを「非機能要件」の切り替えとして足します（`index.html` そのものには入れません）。英語の nav の Requirements (Japanese) と日本語の nav の 要件一覧 がここを指します。

頁には秘密・人の名前・メールアドレスを入れません。
