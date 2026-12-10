---
template: home.html
hide:
  - footer
title: AMATE の AI に、iPhone と Mac から仕事を頼む
description: AMATE の AI は、メールや書類、表、社内のデータを調べ、返信の下書きや資料を作ります。決めた時刻や届いた知らせに合わせて、あなたがいない間も仕事を続けます。このアプリは、その AI に iPhone と Mac から頼むための窓口です。Mac では、メールや表計算など、いま使っているほかのアプリから離れずに頼めます。AI に画面を読ませるのは、あなたが選んだアプリだけです。サインインはパスキーなので、パスワードは要りません。
---

<header class="rh-hero">
  <p class="rh-eyebrow">amate for Apple platforms <span aria-hidden="true">·</span> AMATE のアプリ、open source <a class="rh-lang" href="../" hreflang="en" lang="en">English</a></p>
  <h1>AMATE の AI に、iPhone と Mac から仕事を頼む</h1>
  <p class="rh-lead">AMATE の AI は、メールや書類、表、社内のデータを調べ、返信の下書きや資料を作ります。決めた時刻や届いた知らせに合わせて、あなたがいない間も仕事を続けます。このアプリは、その AI に iPhone と Mac から頼むための窓口です。Mac では、メールや表計算など、いま使っているほかのアプリから離れずに頼めます。AI に画面を読ませるのは、あなたが選んだアプリだけです。サインインはパスキーなので、パスワードは要りません。</p>
  <p class="rh-actions">
    <a class="rh-button rh-button--primary" href="#start">使い始める</a>
    <a class="rh-button" href="mac/">Mac 版と AMATE Desk</a>
    <a class="rh-button" href="https://github.com/son-risa/amate-apple">GitHub</a>
  </p>
  <ul class="rh-status" aria-label="いまの状態">
    <li><code>v0.1.0</code></li>
    <li>iPhone・Mac は TestFlight だけ</li>
    <li>AMATE Desk は開発中</li>
    <li>MIT License</li>
  </ul>
</header>

<section class="rh-section" aria-labelledby="usecases">
  <h2 id="usecases">ユースケース</h2>
  <div class="rh-grid rh-grid--2x2">
    <article class="rh-card">
      <h3>外出先から頼み、終わったら知らせを受ける</h3>
      <p>iPhone で「先月の請求のメールを集めて一覧にして」と頼みます。AI が調べてまとめ、返事をすると通知が来ます。結果は会話で確かめ、続けて頼めます。</p>
      <p class="rh-scope">いま。TestFlight で配っています。</p>
    </article>
    <article class="rh-card">
      <h3>作業中の画面から離れずに頼む</h3>
      <p>Mac でメールを開いたまま、キーで入力欄を出します。選んだ文や画面の写しを添えて、返信の下書きや表の直しを頼みます。</p>
      <p class="rh-scope">いま。TestFlight で配っています。</p>
    </article>
    <article class="rh-card">
      <h3>いない間も AI が仕事を続ける</h3>
      <p>毎朝の受信箱の仕分けと返信の下書き、朝のまとめなど、決めた時刻の仕事を AI が続けます。何が動いているかは AMATE のアプリで見られます。</p>
      <p class="rh-scope">いま。TestFlight で配っています。</p>
    </article>
    <article class="rh-card">
      <h3>業務の画面を AI に読ませる</h3>
      <p>会計や販売管理などのアプリの画面を AI が読み、転記や照合の下準備をします。読むだけで、押す・打つはしません。</p>
      <p class="rh-scope">開発中です。</p>
    </article>
  </div>
</section>

<section class="rh-section" aria-labelledby="ai">
  <h2 id="ai">AMATE の AI がすること</h2>
  <ul class="rh-list">
    <li>AI は常に動いていて、それぞれ自分の作業場と記憶を持ちます。決めた時刻や外から届いた知らせに合わせて、人がいない間も仕事を続けます。</li>
    <li>社内のメモ・メール・書類・データベース・Web をまとめて調べます。</li>
    <li>過去に送ったメールから書き方を覚え、受信箱を決まった時刻に仕分けて、返信の下書きを作ります。</li>
    <li>社内向けの小さな Web アプリを作り、必要な人に公開します。</li>
    <li>人ごとの workspace に加え、チャンネルやプロジェクトでチームでも使えます。</li>
  </ul>
  <ul class="rh-list">
    <li><strong>AMATE</strong> は、この仕事をするサービスです。サーバで動き、ブラウザでは <code>https://app.amate.ai</code> で使います。会話・file・設定は、そこの workspace に置かれます。</li>
    <li><strong>AMATE のアプリ</strong>（amate for Apple platforms）は、その workspace を iPhone と Mac から使うための窓口です。MIT License の open source です。</li>
    <li><strong>サインイン</strong>は、<a href="https://docs.amate.ai/idp/ja/">rust-idp</a> を通ります。rust-idp は <code>https://id.amate.ai</code> で動く、パスキーでログインする OpenID Provider です。AMATE のサーバが rust-idp の OpenID の client で、<code>private_key_jwt</code> で名乗ります。</li>
  </ul>
</section>

<section class="rh-section" aria-labelledby="principles">
  <h2 id="principles">設計方針</h2>
  <div class="rh-grid rh-grid--3">
    <article class="rh-card">
      <h3>仕事をするのは AMATE の AI、アプリは窓口</h3>
      <p>AI は自分の作業場と記憶を持ち、頼みと結果は workspace に残ります。iPhone からもブラウザからも、会話の続きを頼めます。ひとりでもチームでも使えます。</p>
      <p class="rh-gaveup"><span>諦めたこと</span>端末だけで済む機能。会話を端末に残さないので、AMATE のアプリはつながらない所では使えません。</p>
      <p class="rh-src"><a href="features/">iPhone 版でできること</a> <a href="sign-in-and-data/">サインインとデータ</a></p>
    </article>
    <article class="rh-card">
      <h3>AI に見せるものは本人が決め、いつでも止められる</h3>
      <p>AI が読むのは、選んだアプリだけです。読んでいる間は画面に印が出て、キー 1 つで止まります。画面のロック中は読みません。</p>
      <p class="rh-gaveup"><span>諦めたこと</span>書き込みや押す操作は、まだしません。</p>
      <p class="rh-src"><a href="https://github.com/son-risa/amate-apple/blob/main/AmateDesk/ReadPlan.swift">AmateDesk/ReadPlan.swift</a> <a href="https://github.com/son-risa/amate-apple/blob/main/AmateDesk/AppList.swift">AmateDesk/AppList.swift</a></p>
    </article>
    <article class="rh-card">
      <h3>パスワードを使わない</h3>
      <p>サインインはパスキーだけです。盗まれて使い回されるパスワードを持ちません。AMATE のアプリはパスキーを見ず、AMATE の portal から session を受け取って Keychain に持ちます。</p>
      <p class="rh-gaveup"><span>諦めたこと</span>サインインは毎回ブラウザのシートを通ります。</p>
      <p class="rh-src"><a href="sign-in-and-data/">サインインとデータ</a> <a href="https://github.com/son-risa/amate-apple/blob/main/AmateMac/MacAccount.swift">AmateMac/MacAccount.swift</a></p>
    </article>
  </div>
</section>

<section class="rh-section" aria-labelledby="features">
  <h2 id="features">特徴</h2>
  <div class="rh-grid rh-grid--3">
    <article class="rh-card rh-feature">
      <h3>会話（iPhone）</h3>
      <p>会話の一覧・検索・新しい会話。file・写真・動画の添付、モデルの選択、workspace のほかの機能を開くこと。</p>
      <p class="rh-scope">範囲: AMATE のアプリは会話の履歴を持ちません。開くたびに workspace から読みます。</p>
      <p class="rh-src"><a href="features/">iPhone 版でできること</a></p>
    </article>
    <article class="rh-card rh-feature">
      <h3>声（iPhone）</h3>
      <p>AMATE との音声通話（iOS は通話として示します）と、打つかわりに話す口述。</p>
      <p class="rh-scope">範囲: 声は OpenAI に渡ります。音声通話では、端末が OpenAI に直に通信します。</p>
      <p class="rh-src"><a href="privacy/">プライバシー</a></p>
    </article>
    <article class="rh-card rh-feature">
      <h3>返事の通知（iPhone）</h3>
      <p>workspace が許すと、AMATE が返事をしたときに知らせます。通知を押すと、その会話が開きます。</p>
      <p class="rh-scope">範囲: 会話に属さない通知は出しません。</p>
      <p class="rh-src"><a href="https://github.com/son-risa/amate-apple/blob/main/Amate/AppDelegate.swift">Amate/AppDelegate.swift</a></p>
    </article>
    <article class="rh-card rh-feature">
      <h3>すぐ頼む（Mac）</h3>
      <p>Option-Command-A で、前にあるほかのアプリの上に入力欄が開きます。画像を貼る・落とす、窓の写しを添える、ほかのアプリで選んだ文を「サービス」の Ask AMATE で渡す、ができます。答えは欄に流れて出ます。</p>
      <p class="rh-scope">範囲: 添えられるのは画像だけで、PDF はまだです。承認はブラウザで答えます。</p>
      <p class="rh-src"><a href="https://github.com/son-risa/amate-apple/blob/main/AmateMac/QuickAskPanel.swift">AmateMac/QuickAskPanel.swift</a></p>
    </article>
    <article class="rh-card rh-feature">
      <h3>選んだアプリを読む（AMATE Desk）</h3>
      <p>AMATE は、選んだアプリの前の窓を見て、一覧や表をスクロールし、行・セル・タブを選べます。Mac の AMATE のアプリは、操作の前に 1 つずつ Mac の中の記録に書きます。</p>
      <p class="rh-scope">範囲: 開発中。読むだけです。記録はいまは Mac の中に留まります。</p>
      <p class="rh-src"><a href="https://github.com/son-risa/amate-apple/blob/main/AmateMac/DeskTool.swift">AmateMac/DeskTool.swift</a> <a href="https://github.com/son-risa/amate-apple/blob/main/AmateMac/DeskJournal.swift">AmateMac/DeskJournal.swift</a></p>
    </article>
    <article class="rh-card rh-feature">
      <h3>パスキーでサインイン</h3>
      <p>iPhone と Mac の AMATE のアプリは、AMATE の portal のサインインの頁で、パスキーを使ってサインインします。AMATE のアプリは portal の session を受け取り、Keychain に持ちます。</p>
      <p class="rh-scope">範囲: AMATE のアプリはパスキーを見ず、rust-idp とも直に通信しません。session に refresh token はありません。</p>
      <p class="rh-src"><a href="sign-in-and-data/">サインインとデータ</a></p>
    </article>
  </div>
</section>

<section class="rh-section" aria-labelledby="architecture">
  <h2 id="architecture">構成</h2>
  <figure class="rh-figure">
    <svg class="rh-diagram rh-diagram--wide" viewBox="0 0 720 330" role="img" aria-labelledby="arch-wide-title">
      <title id="arch-wide-title">iPhone と Mac の AMATE のアプリは AMATE のサーバと通信する。AMATE のサーバは rust-idp を通して人をサインインさせ、AI のモデルを使う。Mac では、開発中の AMATE Desk が、同じ Mac の AMATE のアプリとだけ通信し、選んだアプリを読む。</title>
      <g class="d-node">
        <rect x="10" y="20" width="180" height="56" rx="6"/>
        <text x="100" y="44" class="d-title">AMATE のアプリ</text>
        <text x="100" y="63" class="d-sub">iPhone · iOS 18 以降</text>
        <rect x="10" y="120" width="180" height="56" rx="6"/>
        <text x="100" y="144" class="d-title">AMATE のアプリ</text>
        <text x="100" y="163" class="d-sub">Mac · メニューバー</text>
        <rect x="290" y="250" width="180" height="56" rx="6"/>
        <text x="380" y="274" class="d-title">選んだアプリ</text>
        <text x="380" y="293" class="d-sub">同じ Mac の中</text>
      </g>
      <g class="d-swap">
        <rect x="10" y="250" width="180" height="56" rx="6"/>
      </g>
      <g class="d-text">
        <text x="100" y="274" class="d-title">AMATE Desk</text>
        <text x="100" y="293" class="d-sub">通信しない · 読むだけ</text>
      </g>
      <g class="d-edge">
        <path d="M190 48 L290 90"/><path d="M190 148 L290 140"/>
        <path d="M40 176 V250"/><path d="M190 278 H290"/>
        <path d="M470 68 H572"/><path d="M470 148 H572"/>
      </g>
      <g class="d-label">
        <text x="115" y="210">状態 · 読む操作</text>
        <text x="115" y="226">（Mac の中だけ）</text>
        <text x="240" y="270">読む</text>
        <text x="521" y="60">OpenID Connect</text>
        <text x="521" y="84">private_key_jwt</text>
      </g>
      <rect class="d-frame" x="290" y="40" width="180" height="150" rx="8"/>
      <text x="380" y="100" class="d-title d-accent">AMATE</text>
      <text x="380" y="122" class="d-sub">会話と仕事</text>
      <text x="380" y="142" class="d-sub">app.amate.ai</text>
      <g class="d-node">
        <rect x="572" y="40" width="140" height="56" rx="6"/>
        <text x="642" y="64" class="d-title">rust-idp</text>
        <text x="642" y="83" class="d-sub">id.amate.ai · パスキー</text>
        <rect x="572" y="120" width="140" height="56" rx="6"/>
        <text x="642" y="144" class="d-title">AI のモデル</text>
        <text x="642" y="163" class="d-sub">workspace が使う</text>
      </g>
      <g class="d-legend">
        <rect class="d-swap-key" x="560" y="270" width="28" height="16" rx="3"/>
        <text x="596" y="283">開発中</text>
      </g>
    </svg>
    <svg class="rh-diagram rh-diagram--tall" viewBox="0 0 340 450" role="img" aria-labelledby="arch-tall-title">
      <title id="arch-tall-title">開発中の AMATE Desk は、選んだアプリを読み、Mac の AMATE のアプリとだけ通信する。iPhone と Mac の AMATE のアプリは AMATE のサーバと通信し、AMATE のサーバは rust-idp を通して人をサインインさせ、AI のモデルを使う。</title>
      <g class="d-node">
        <rect x="4" y="8" width="160" height="56" rx="6"/>
        <text x="84" y="32" class="d-title">選んだアプリ</text>
        <text x="84" y="50" class="d-sub">同じ Mac の中</text>
        <rect x="4" y="110" width="160" height="56" rx="6"/>
        <text x="84" y="134" class="d-title">AMATE のアプリ</text>
        <text x="84" y="152" class="d-sub">iPhone · iOS 18 以降</text>
        <rect x="176" y="110" width="160" height="56" rx="6"/>
        <text x="256" y="134" class="d-title">AMATE のアプリ</text>
        <text x="256" y="152" class="d-sub">Mac · メニューバー</text>
      </g>
      <g class="d-swap">
        <rect x="176" y="8" width="160" height="56" rx="6"/>
      </g>
      <g class="d-text">
        <text x="256" y="32" class="d-title">AMATE Desk</text>
        <text x="256" y="50" class="d-sub">読むだけ</text>
      </g>
      <g class="d-edge">
        <path d="M176 36 H164"/><path d="M256 64 V110"/>
        <path d="M84 166 V210"/><path d="M256 166 V210"/>
        <path d="M84 280 V330"/><path d="M256 280 V330"/>
      </g>
      <rect class="d-frame" x="4" y="210" width="332" height="70" rx="8"/>
      <text x="170" y="240" class="d-title d-accent">AMATE</text>
      <text x="170" y="262" class="d-sub">会話と仕事 · app.amate.ai</text>
      <g class="d-node">
        <rect x="4" y="330" width="160" height="64" rx="6"/>
        <text x="84" y="354" class="d-title">rust-idp</text>
        <text x="84" y="372" class="d-sub">パスキー</text>
        <text x="84" y="388" class="d-sub">private_key_jwt</text>
        <rect x="176" y="330" width="160" height="64" rx="6"/>
        <text x="256" y="354" class="d-title">AI のモデル</text>
        <text x="256" y="372" class="d-sub">workspace が使う</text>
      </g>
      <g class="d-legend">
        <rect class="d-swap-key" x="80" y="418" width="28" height="16" rx="3"/>
        <text x="116" y="431">開発中</text>
      </g>
    </svg>
    <figcaption>サインインでは、AMATE のアプリが portal の頁をブラウザのシートで開き、portal が rust-idp へ送り、そこでパスキーを使います。AMATE のアプリが rust-idp と直に通信することはありません。AMATE Desk が別のアプリなのは、ほかのアプリを読むにはアクセシビリティと画面収録の許可が要り、sandbox の中の AMATE のアプリはこの許可を持てないからです。AMATE Desk は自分では通信しません（<a href="mac/">Mac 版と AMATE Desk</a>）。音声通話の間は、iPhone が OpenAI とも直に通信します。</figcaption>
  </figure>
</section>

<section class="rh-section" aria-labelledby="start">
  <h2 id="start">使い始める</h2>
  <div class="rh-grid rh-grid--2">
    <article class="rh-card">
      <h3>AMATE のアプリを試す</h3>
      <p>iPhone と Mac の AMATE のアプリは、TestFlight で試す人に配っています。App Store には出していません。AMATE のアカウントと、そのパスキーが要ります。</p>
      <p class="rh-scope">iPhone は iOS 18.0 以降、Mac は macOS 15.0 以降。AMATE Desk はまだ配っていません。</p>
    </article>
    <article class="rh-card">
      <h3>ソースから組み立てる</h3>
      <p>Xcode の project は、<code>project.yml</code> から XcodeGen で作ります。scheme は <code>Amate</code>（iPhone）・<code>AmateMac</code>・<code>AmateDesk</code> です。</p>
      <pre><code>brew install xcodegen && xcodegen generate
open Amate.xcodeproj</code></pre>
      <p class="rh-scope">AMATE Desk は、先に <code>scripts/build-desk.sh</code> を走らせます（Rust と CMake が要ります）。provisioning profile なしで組んだ Mac の AMATE のアプリには <code>AMATE_KEYCHAIN_CONDITION=AMATE_FILE_KEYCHAIN</code> が要ります。</p>
    </article>
  </div>
  <p><a href="developers/">開発者向け</a></p>
</section>

<section class="rh-section" aria-labelledby="nongoals">
  <h2 id="nongoals">やらないこと</h2>
  <ul class="rh-list">
    <li>App Store では配っていません。TestFlight で試す人に配っています。</li>
    <li>ほかのサービスからのサインインの承認（CIBA）はしません。AMATE のアプリから外しました。rust-idp 自身の Web の頁では、いまも承認できます。</li>
    <li>会話の中の AMATE の返事のほかは、通知を出しません。</li>
    <li>会話の履歴を端末に持ちません。発行元へは何も送りません。分析・広告・追跡はありません。</li>
    <li>Mac の AMATE のアプリには、会話の一覧と声はありません。入力欄を開くたびに新しい会話を始めます。前の会話はブラウザで開きます。</li>
    <li>AMATE Desk は、文字を打たず、ボタンを押さず、ほかのアプリを開かず、選んでいないアプリを読みません。自分で更新もしません。</li>
  </ul>
  <p class="rh-src"><a href="https://github.com/son-risa/amate-apple/blob/main/README.md">README.md</a> <a href="privacy/">プライバシー</a></p>
</section>

<section class="rh-section" aria-labelledby="status">
  <h2 id="status">状態と今後</h2>
  <ul class="rh-list">
    <li>版は 0.1.0 です。iPhone と Mac の AMATE のアプリは、TestFlight で試す人に配っています。</li>
    <li>AMATE Desk は、選んだアプリを読めます。署名して Apple の公証を通した build は、GitHub Releases の下書きにあり、まだ公開していません。</li>
    <li>次は、AMATE Desk を GitHub Releases で配ること、Mac の操作の記録を AMATE のサーバへ送ること、その後に書き込む操作です。書き込む操作は、そのたびに本人の iPhone でパスキーを使って先に承認します。</li>
    <li>App Store へは、AMATE のアプリのデザインが決まってから出します。時期は知らせていません。</li>
  </ul>
  <p class="rh-src"><a href="in-development/">開発中のもの</a> <a href="plan/">これからの計画</a></p>
</section>
