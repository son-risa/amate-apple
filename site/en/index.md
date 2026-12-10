---
template: home.html
hide:
  - footer
title: The AMATE app for iPhone and Mac
description: The AMATE app for iPhone and Mac. On the Mac, you can ask AMATE without leaving the app you are working in, such as Mail or a spreadsheet. AMATE reads only the apps you choose. You sign in with a passkey, so there is no password to remember.
---

<header class="rh-hero">
  <p class="rh-eyebrow">amate for Apple platforms <span aria-hidden="true">·</span> the AMATE app, open source <a class="rh-lang" href="ja/" hreflang="ja" lang="ja">日本語</a></p>
  <h1>The AMATE app for iPhone and Mac</h1>
  <p class="rh-lead">The AMATE app for iPhone and Mac. On the Mac, you can ask AMATE without leaving the app you are working in, such as Mail or a spreadsheet. AMATE reads only the apps you choose. You sign in with a passkey, so there is no password to remember.</p>
  <p class="rh-actions">
    <a class="rh-button rh-button--primary" href="#start">Get started</a>
    <a class="rh-button" href="mac/">Mac app and AMATE Desk</a>
    <a class="rh-button" href="https://github.com/son-risa/amate-apple">GitHub</a>
  </p>
  <ul class="rh-status" aria-label="Project status">
    <li><code>v0.1.0</code></li>
    <li>iPhone and Mac: TestFlight only</li>
    <li>AMATE Desk: in development</li>
    <li>MIT License</li>
  </ul>
</header>

<section class="rh-section" aria-labelledby="usecases">
  <h2 id="usecases">Use cases</h2>
  <div class="rh-grid rh-grid--3">
    <article class="rh-card">
      <h3>Work with AMATE from an iPhone</h3>
      <p>Read and continue your conversations, attach photos and files, talk to AMATE by voice, and get a notice when it replies.</p>
      <p class="rh-scope">Today. Through TestFlight.</p>
    </article>
    <article class="rh-card">
      <h3>Ask AMATE on the Mac while you use other apps</h3>
      <p>Press a shortcut over the other app you are using and ask. Add a picture of a window, or send the selected text. Copy a table in the reply straight into a spreadsheet.</p>
      <p class="rh-scope">Today. Through TestFlight.</p>
    </article>
    <article class="rh-card">
      <h3>Let AMATE read the apps you choose</h3>
      <p>With AMATE Desk, AMATE can look at an app you chose, scroll it, and choose a row or a tab, so you do not have to copy what is on the screen.</p>
      <p class="rh-scope">In development. Not given out yet. It only reads.</p>
    </article>
  </div>
</section>

<section class="rh-section" aria-labelledby="principles">
  <h2 id="principles">Design principles</h2>
  <div class="rh-grid rh-grid--3">
    <article class="rh-card">
      <h3>Sign in with a passkey; the AMATE app never holds it</h3>
      <p>The AMATE app opens the AMATE portal's sign-in page in a browser sheet, and the portal sends you to rust-idp, where you use a passkey. The AMATE app never sees the passkey and never talks to rust-idp. What it receives is a portal session, which it keeps in the keychain.</p>
      <p class="rh-gaveup"><span>Gave up</span> a sign-in screen inside the AMATE app. Every sign-in goes through the browser sheet.</p>
      <p class="rh-src"><a href="sign-in-and-data/">Sign-in and data</a> <a href="https://github.com/son-risa/amate-apple/blob/main/AmateMac/MacAccount.swift">AmateMac/MacAccount.swift</a></p>
    </article>
    <article class="rh-card">
      <h3>Reading the screen is a separate app</h3>
      <p>Reading other apps needs the Accessibility and Screen Recording permissions, which a sandboxed app cannot have. So the AMATE app for Mac stays sandboxed and holds the session, and AMATE Desk holds the permissions but has no network access and keeps no secrets. Each checks the other's code signature.</p>
      <p class="rh-gaveup"><span>Gave up</span> doing it all in the AMATE app. AMATE Desk is a second app to install, given out outside the App Store.</p>
      <p class="rh-src"><a href="https://github.com/son-risa/amate-apple/blob/main/docs/development.md#amate-desk">docs/development.md</a></p>
    </article>
    <article class="rh-card">
      <h3>The person decides what AMATE may read</h3>
      <p>AMATE Desk reads only the apps the person chose in its own window; AMATE cannot add to the list. While it reads, a mark with a stop button stays on the screen, and a key stops it from any other app. It refuses while the screen is locked.</p>
      <p class="rh-gaveup"><span>Gave up</span> writing, for now. AMATE Desk does not type, press buttons or open apps.</p>
      <p class="rh-src"><a href="https://github.com/son-risa/amate-apple/blob/main/AmateDesk/ReadPlan.swift">AmateDesk/ReadPlan.swift</a> <a href="https://github.com/son-risa/amate-apple/blob/main/AmateDesk/AppList.swift">AmateDesk/AppList.swift</a></p>
    </article>
  </div>
</section>

<section class="rh-section" aria-labelledby="features">
  <h2 id="features">Features</h2>
  <div class="rh-grid rh-grid--3">
    <article class="rh-card rh-feature">
      <h3>Conversations (iPhone)</h3>
      <p>List, search and start conversations, attach files, photos and videos, choose the model, and open the other parts of the workspace.</p>
      <p class="rh-scope">Scope: the AMATE app keeps no conversation history. It loads conversations from the workspace.</p>
      <p class="rh-src"><a href="features/">What the iPhone app does</a></p>
    </article>
    <article class="rh-card rh-feature">
      <h3>Voice (iPhone)</h3>
      <p>A live voice call with AMATE, shown by iOS as a call, and dictation instead of typing.</p>
      <p class="rh-scope">Scope: voice goes to OpenAI. A live call connects the device to OpenAI directly.</p>
      <p class="rh-src"><a href="privacy/">Privacy</a></p>
    </article>
    <article class="rh-card rh-feature">
      <h3>Reply notices (iPhone)</h3>
      <p>When the workspace allows it, AMATE notifies you when it replies. Tapping the notice opens the conversation.</p>
      <p class="rh-scope">Scope: a notice that belongs to no conversation is not shown.</p>
      <p class="rh-src"><a href="https://github.com/son-risa/amate-apple/blob/main/Amate/AppDelegate.swift">Amate/AppDelegate.swift</a></p>
    </article>
    <article class="rh-card rh-feature">
      <h3>Quick request (Mac)</h3>
      <p>Option-Command-A opens a panel over the other app in front. Paste or drop an image, add a picture of a window, or use Services &gt; Ask AMATE on text selected in another app. The reply streams into the panel.</p>
      <p class="rh-scope">Scope: images only, no PDFs. Approvals are answered in the browser.</p>
      <p class="rh-src"><a href="https://github.com/son-risa/amate-apple/blob/main/AmateMac/QuickAskPanel.swift">AmateMac/QuickAskPanel.swift</a></p>
    </article>
    <article class="rh-card rh-feature">
      <h3>Reading the apps you chose (AMATE Desk)</h3>
      <p>AMATE can look at the front window of an app you chose, scroll a list or table, and choose a row, cell or tab. Each step is written to a record on the Mac before it runs.</p>
      <p class="rh-scope">Scope: in development. Reads only. The record stays on the Mac for now.</p>
      <p class="rh-src"><a href="https://github.com/son-risa/amate-apple/blob/main/AmateMac/DeskTool.swift">AmateMac/DeskTool.swift</a> <a href="https://github.com/son-risa/amate-apple/blob/main/AmateMac/DeskJournal.swift">AmateMac/DeskJournal.swift</a></p>
    </article>
    <article class="rh-card rh-feature">
      <h3>Passkey sign-in</h3>
      <p>The AMATE app on iPhone and on Mac signs in on the AMATE portal's own page, where you use a passkey. It receives a portal session and keeps it in the keychain.</p>
      <p class="rh-scope">Scope: the AMATE app never sees the passkey and does not talk to rust-idp. The session has no refresh token.</p>
      <p class="rh-src"><a href="sign-in-and-data/">Sign-in and data</a></p>
    </article>
  </div>
</section>

<section class="rh-section" aria-labelledby="amate">
  <h2 id="amate">AMATE and the AMATE app</h2>
  <ul class="rh-list">
    <li><strong>AMATE</strong> is the service where conversations and work happen. It runs on the server; people use it in a browser at <code>https://app.amate.ai</code>. Your conversations, files and settings are kept there, in your workspace.</li>
    <li><strong>The AMATE app</strong> (amate for Apple platforms) is the iPhone and Mac window to the same workspace. It is open source under the MIT License. What you do in the AMATE app goes to the workspace, and what you see comes from it.</li>
    <li><strong>Sign-in</strong> goes through <a href="https://docs.amate.ai/idp/">rust-idp</a>, a passkey-first OpenID Provider at <code>https://id.amate.ai</code>. AMATE's server is the OpenID client of rust-idp and proves who it is with <code>private_key_jwt</code>. The AMATE app only opens the portal's sign-in page and receives a portal session at the end.</li>
    <li>This site describes the AMATE app. How the workspace keeps your data is decided by the workspace's operator.</li>
  </ul>
</section>

<section class="rh-section" aria-labelledby="architecture">
  <h2 id="architecture">Architecture</h2>
  <figure class="rh-figure">
    <svg class="rh-diagram rh-diagram--wide" viewBox="0 0 720 330" role="img" aria-labelledby="arch-wide-title">
      <title id="arch-wide-title">The AMATE app on iPhone and on Mac talks to AMATE's server. AMATE's server signs people in through rust-idp and uses AI models. On the Mac, AMATE Desk, in development, talks only to the AMATE app on the same Mac and reads the apps the person chose.</title>
      <g class="d-node">
        <rect x="10" y="20" width="180" height="56" rx="6"/>
        <text x="100" y="44" class="d-title">AMATE app</text>
        <text x="100" y="63" class="d-sub">iPhone · iOS 18 or later</text>
        <rect x="10" y="120" width="180" height="56" rx="6"/>
        <text x="100" y="144" class="d-title">AMATE app</text>
        <text x="100" y="163" class="d-sub">Mac · menu bar</text>
        <rect x="290" y="250" width="180" height="56" rx="6"/>
        <text x="380" y="274" class="d-title">Apps you chose</text>
        <text x="380" y="293" class="d-sub">on the same Mac</text>
      </g>
      <g class="d-swap">
        <rect x="10" y="250" width="180" height="56" rx="6"/>
      </g>
      <g class="d-text">
        <text x="100" y="274" class="d-title">AMATE Desk</text>
        <text x="100" y="293" class="d-sub">no network · reads only</text>
      </g>
      <g class="d-edge">
        <path d="M190 48 L290 90"/><path d="M190 148 L290 140"/>
        <path d="M40 176 V250"/><path d="M190 278 H290"/>
        <path d="M470 68 H572"/><path d="M470 148 H572"/>
      </g>
      <g class="d-label">
        <text x="115" y="210">status · read steps</text>
        <text x="115" y="226">(on the Mac only)</text>
        <text x="240" y="270">reads</text>
        <text x="521" y="60">OpenID Connect</text>
        <text x="521" y="84">private_key_jwt</text>
      </g>
      <rect class="d-frame" x="290" y="40" width="180" height="150" rx="8"/>
      <text x="380" y="100" class="d-title d-accent">AMATE</text>
      <text x="380" y="122" class="d-sub">conversations and work</text>
      <text x="380" y="142" class="d-sub">app.amate.ai</text>
      <g class="d-node">
        <rect x="572" y="40" width="140" height="56" rx="6"/>
        <text x="642" y="64" class="d-title">rust-idp</text>
        <text x="642" y="83" class="d-sub">id.amate.ai · passkeys</text>
        <rect x="572" y="120" width="140" height="56" rx="6"/>
        <text x="642" y="144" class="d-title">AI models</text>
        <text x="642" y="163" class="d-sub">used by the workspace</text>
      </g>
      <g class="d-legend">
        <rect class="d-swap-key" x="560" y="270" width="28" height="16" rx="3"/>
        <text x="596" y="283">in development</text>
      </g>
    </svg>
    <svg class="rh-diagram rh-diagram--tall" viewBox="0 0 340 450" role="img" aria-labelledby="arch-tall-title">
      <title id="arch-tall-title">AMATE Desk, in development, reads the apps the person chose and talks only to the AMATE app for Mac. The AMATE app on iPhone and on Mac talks to AMATE's server, which signs people in through rust-idp and uses AI models.</title>
      <g class="d-node">
        <rect x="4" y="8" width="160" height="56" rx="6"/>
        <text x="84" y="32" class="d-title">Apps you chose</text>
        <text x="84" y="50" class="d-sub">on the same Mac</text>
        <rect x="4" y="110" width="160" height="56" rx="6"/>
        <text x="84" y="134" class="d-title">AMATE app</text>
        <text x="84" y="152" class="d-sub">iPhone · iOS 18 or later</text>
        <rect x="176" y="110" width="160" height="56" rx="6"/>
        <text x="256" y="134" class="d-title">AMATE app</text>
        <text x="256" y="152" class="d-sub">Mac · menu bar</text>
      </g>
      <g class="d-swap">
        <rect x="176" y="8" width="160" height="56" rx="6"/>
      </g>
      <g class="d-text">
        <text x="256" y="32" class="d-title">AMATE Desk</text>
        <text x="256" y="50" class="d-sub">reads only</text>
      </g>
      <g class="d-edge">
        <path d="M176 36 H164"/><path d="M256 64 V110"/>
        <path d="M84 166 V210"/><path d="M256 166 V210"/>
        <path d="M84 280 V330"/><path d="M256 280 V330"/>
      </g>
      <rect class="d-frame" x="4" y="210" width="332" height="70" rx="8"/>
      <text x="170" y="240" class="d-title d-accent">AMATE</text>
      <text x="170" y="262" class="d-sub">conversations and work · app.amate.ai</text>
      <g class="d-node">
        <rect x="4" y="330" width="160" height="64" rx="6"/>
        <text x="84" y="354" class="d-title">rust-idp</text>
        <text x="84" y="372" class="d-sub">passkeys</text>
        <text x="84" y="388" class="d-sub">private_key_jwt</text>
        <rect x="176" y="330" width="160" height="64" rx="6"/>
        <text x="256" y="354" class="d-title">AI models</text>
        <text x="256" y="372" class="d-sub">used by the workspace</text>
      </g>
      <g class="d-legend">
        <rect class="d-swap-key" x="80" y="418" width="28" height="16" rx="3"/>
        <text x="116" y="431">in development</text>
      </g>
    </svg>
    <figcaption>To sign in, the AMATE app opens the portal's page in a browser sheet; the portal sends you to rust-idp, where you use a passkey. The AMATE app never talks to rust-idp itself. During a live voice call, the iPhone also connects to OpenAI directly.</figcaption>
  </figure>
</section>

<section class="rh-section" aria-labelledby="start">
  <h2 id="start">Get started</h2>
  <div class="rh-grid rh-grid--2">
    <article class="rh-card">
      <h3>Try the AMATE app</h3>
      <p>The AMATE app for iPhone and for Mac is shared with testers through TestFlight. It is not on the App Store. You need an AMATE account and a passkey for it.</p>
      <p class="rh-scope">iPhone: iOS 18.0 or later. Mac: macOS 15.0 or later. AMATE Desk is not given out yet.</p>
    </article>
    <article class="rh-card">
      <h3>Build from source</h3>
      <p>The Xcode project is generated from <code>project.yml</code> with XcodeGen. The schemes are <code>Amate</code> (iPhone), <code>AmateMac</code> and <code>AmateDesk</code>.</p>
      <pre><code>brew install xcodegen && xcodegen generate
open Amate.xcodeproj</code></pre>
      <p class="rh-scope">AMATE Desk needs <code>scripts/build-desk.sh</code> first (Rust and CMake). The AMATE app for Mac, built without a provisioning profile, needs <code>AMATE_KEYCHAIN_CONDITION=AMATE_FILE_KEYCHAIN</code>.</p>
    </article>
  </div>
  <p><a href="developers/">For developers</a></p>
</section>

<section class="rh-section" aria-labelledby="nongoals">
  <h2 id="nongoals">What it does not do</h2>
  <ul class="rh-list">
    <li>It is not on the App Store. Builds go to testers through TestFlight.</li>
    <li>It does not approve sign-in requests from other services (CIBA). That was taken out of the AMATE app; rust-idp's own web page still approves them.</li>
    <li>It shows no notices other than AMATE's replies in a conversation.</li>
    <li>It keeps no conversation history on the device, and sends nothing to its publisher: no analytics, advertising or tracking.</li>
    <li>The AMATE app for Mac has no conversation list and no voice. Each time the panel opens, it starts a new conversation; earlier ones open in the browser.</li>
    <li>AMATE Desk does not type, press buttons, open other apps, or read an app you did not choose. It does not update itself.</li>
  </ul>
  <p class="rh-src"><a href="https://github.com/son-risa/amate-apple/blob/main/README.md">README.md</a> <a href="privacy/">Privacy</a></p>
</section>

<section class="rh-section" aria-labelledby="status">
  <h2 id="status">Status and next steps</h2>
  <ul class="rh-list">
    <li>Version 0.1.0. The AMATE app for iPhone and for Mac goes to testers through TestFlight.</li>
    <li>AMATE Desk can read the apps you choose. A signed and notarized build is ready as a draft on GitHub Releases and is not published yet.</li>
    <li>Next: give out AMATE Desk on GitHub Releases, send the Mac's record of steps to AMATE's server, and then steps that write, each approved on the person's iPhone with a passkey first.</li>
    <li>The App Store comes after the AMATE app's design is settled. We do not announce dates.</li>
  </ul>
  <p class="rh-src"><a href="in-development/">In development</a> <a href="ja/plan/">Plans (Japanese)</a></p>
</section>
