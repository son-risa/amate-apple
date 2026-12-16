# Legend (a copy of the legend on the amate seven-lists page)

## Permission columns

- **サインイン前の人**: アプリを開いたが、端末に portal の session が無い人
- **サインインした利用者**: 端末に portal の session があり、身元（/me）が取れた人
- **仕組み**: OS が渡すきっかけ（通知・401 の答え）で動くアプリの中の処理

## Relations to the object


## Permission marks

- 可: can
- 条件つき: can when the conditions are met (the conditions are on the entry line)
- 断: cannot (the entry exists but refuses)
- 口無し: cannot (this actor has no path to the entry)
- 該当しない: does not apply to this actor
- 未確認: not checked yet. This does not mean "cannot"
- Permissions: no row: the permission table has no row for the operation (no cell in any column). For example, it runs on an internal trigger, or only an operations tool runs it. The text in parentheses and the note give the reason

## Entry fields

- **条件**
- **根拠**
- **疑い・残り**

## Screen terms

- **画面**: 開いて見る 1 枚の画面です。
- **メニュー**: 画面の中の項目 1 つです。下の帯・アカウントのメニュー・More のタイルなど、押すと別の画面を開くか操作を呼びます。
- **面の入口**: その面の一番外側の枠です。木の根に置いています。
- **移る**: 押すと別の画面へ移ります。
- **操作**: 押すと端末の操作が動きます。
- **画面の中だけ**: 押しても AMATE への要求も端末の操作も出さないメニューです。
- **表に無い**: 押すと何かが動くのに、表にその操作の行がありません。

## obj_legend

日本語の名（括弧の中の名）。括弧の中は、その物が端末のどこに在るか（Keychain・UserDefaults の鍵・file・OS の許可）です。

## table_note

出所: amate-apple のコード（上流の写し upstream/qm-ios/QM に patches/qm-ios のパッチを当てた木と、Amate/）を読んで書いた。表の行は端末の中の物を読む・変える操作だけで、AMATE の portal に出す要求は外部の物×処理の行にした。範囲は site/requirements/README_ja.md のとおり。

## st_name

名の頭は、設定がどこに在るかを表します。

- **xcconfig:**・**project.yml:**: build の設定 file
- **UserDefaults:**: 端末の UserDefaults の鍵
- **OS の許可:**: 端末の OS の設定にある許可

## st_kind

設定が何に効くかで分けています。

- **infra**: build して配る人が決める土台（宛先・通知の環境・build の構成）
- **user**: 端末の利用者が変える設定と許可
- **test**: UI 試験のときだけ使う起動の引数

## st_scope

括弧の外は設定が効く広さ、括弧の中は変えられる人です。build の設定は配る版のすべての端末に効き、端末の設定はその端末だけに効きます。

## x_kind

- **外部の相手**: アプリの外のサービス（AMATE の portal・サインイン・OpenAI・composio・logo の配信元）
- **基盤**: OS が仲立ちする土台（APNs）

## x_auth

認証の形です。

- **鍵**: portal の session の cookie など
- **OAuth**: 接続先の認可
- **署名**: OS が確かめる
- **なし**: 認証しない

## x_parents

このシステムを呼ぶ、物×処理×権限の表の操作です。id を押すと表のその行へ移ります。

## xo_lead

アプリが外部の相手と基盤の何を読み・作り・消すかと、それを誰の権限で行うかの表です。AMATE の portal への要求は、アプリが呼ぶ道ごとに 1 行にしています（method はコードから決めきれないので、道だけで分けています）。答えるのはアプリが外部に何をするかで、外部のサービスの中の動きは扱いません。

## xo_dest

結果が入る端末の物と、そこで誰に見えるかです。入らないものは「入らない」と書きます。

## steps_lead

「〜できるようにするには、誰に何を頼み、自分は何を順にするか」に答える一覧です。目的（T-00 の形）ごとに段（T-00-1 の形）を並べ、段ごとに 6 覧の行を名指します。どの段も端末で通しておらず、コードと画面の文から組みました。

## dm_lead

アプリは DB を持たないので、端末に残す物（Keychain の項目・file・一時 file）を行にしています。1 行は持ち物 1 つで、id（D-001 の形）はほかの一覧から指すための番号です。UserDefaults と OS の許可は設定項目に置いています。

## dm_table

端末の持ち物の名です。

## dm_kind

- **端末の持ち物（Keychain）**: Keychain の項目
- **端末の持ち物（file）**: アプリの領域の file と一時 file

## dm_use

この持ち物を読む・書く、物×処理×権限の表の操作の id です。押すとその行へ移ります。

## Promises

"From rows" and "Requirement detail" may show numbers from outside the seven lists (for example numbers starting with P-). They belong to other documents in the system repo and are not in this folder.

"Promises" on a row lists the promises in the ledger that came from that row (active only). The number in parentheses is the requirement detail the promise guards. Tests keep promises. Whether mutation tests checked them is not written in this folder. "none" means the row has no promise. One row can carry several promises, each guarding a different behavior.
