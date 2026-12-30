# Screens: Mac のアプリ

## SC-048 メニューバーのメニューと入力欄のキーの選び（Mac の根）
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-048
- Kind: 画面. Parent: none (root)
- Operations: A-020 (Mac の portal の session（端末の Keychain の項目） / サインインする), A-021 (Mac の portal の session（端末の Keychain の項目） / サインアウトする), A-022 (入力欄を開くキー（端末の UserDefaults の quickAskShortcut） / 変える), A-029 (AMATE Desk の読む状態（同じ Mac の AMATE Desk） / 止める), A-030 (AMATE Desk の状態（同じ Mac の AMATE Desk） / 確かめる)
- Source: `AmateMac/AmateMacApp.swift:8`
- Promises: PRM-86 (RD-86), PRM-120 (RD-120), PRM-130 (RD-130)
- Requirement detail RD-86: On Mac, the app lives in the menu bar and has no Dock icon. Its menu shows the signed-in name and lets the person open the request panel, sign out and quit.
- Requirement detail RD-120: The menu bar menu shows AMATE Desk's state as not installed, installed but not answering, needs setting up (accessibility or screen recording missing), or ready; then when it was last checked and why it is not offered; then Check AMATE Desk, which shows that a check is running until every check ends, and keeps the newest answer.
- Requirement detail RD-130: The menu bar menu offers Stop AMATE Desk Reading only while AMATE Desk is ready. Choosing it asks AMATE Desk to stop and then checks AMATE Desk again, so the menu shows how it stands after the stop. Without a team nothing is asked, and the stop is not taken as done.

## SC-049 開き直しの窓
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-049
- Kind: 画面. Parent: SC-048 (メニューバーのメニューと入力欄のキーの選び（Mac の根）)
- Shown when: 動いているアプリを開き直したとき, 保存した session なしで起動したとき
- Operations: A-020 (Mac の portal の session（端末の Keychain の項目） / サインインする)
- Source: `AmateMac/WelcomeView.swift:42`
- Promises: PRM-87 (RD-87), PRM-94 (RD-94), PRM-97 (RD-97)
- Requirement detail RD-87: When the app is opened again while it runs, or starts without a saved session, it shows a small window, because the menu bar icon can be out of sight.
- Requirement detail RD-94: Signing in from the welcome window opens the browser; the sign-in code it returns is redeemed for the portal_session cookie, which is kept in the Keychain, and the menu then shows the person's display name, or the user id when there is none. Cancelling the browser returns to signed out without an error; a browser failure shows its error. Started without a saved session, the app stays signed out and asks the server nothing.
- Requirement detail RD-97: Services > Ask AMATE always keeps the selected text for the request. Signed in, it opens the request panel; signed out, it shows the welcome window of RD-87, and the text waits for the panel that opens after signing in.

## SC-050 一言で頼む入力欄
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-050
- Kind: 画面. Parent: SC-048 (メニューバーのメニューと入力欄のキーの選び（Mac の根）)
- Shown when: サインインしているときに、決めたキーかメニューの Ask AMATE… を使ったとき
- Operations: A-023 (クリップボードの画像・引き込んだ画像（添付） / 添付にする), A-024 (ほかの app で選んだ文字（サービスの Ask AMATE） / 受け取る), A-025 (クリップボードの文字（答え・答えの表） / 答えを写す), A-026 (画面の写し（本人が選んだ窓か画面） / 撮る)
- Source: `AmateMac/QuickAskView.swift:5`
- Promises: PRM-88 (RD-88), PRM-89 (RD-89), PRM-97 (RD-97), PRM-98 (RD-98), PRM-99 (RD-99), PRM-100 (RD-100), PRM-101 (RD-101), PRM-102 (RD-102), PRM-103 (RD-103), PRM-109 (RD-109)
- Requirement detail RD-88: While the person is signed in, a shortcut, Option-Command-A unless the person picks another, opens the request panel in front of any app. Signed out, it shows the small window of RD-87 instead. The shortcut needs no Accessibility or Input Monitoring permission.
- Requirement detail RD-89: Each time the panel opens it starts a new conversation; what is typed while it stays open continues that conversation.
- Requirement detail RD-97: Services > Ask AMATE always keeps the selected text for the request. Signed in, it opens the request panel; signed out, it shows the welcome window of RD-87, and the text waits for the panel that opens after signing in.
- Requirement detail RD-98: A request is sent only after /me names the person; if that lookup fails, the error is shown, nothing is posted and the typed text stays. Text typed while a request is being sent stays in the field. After Start Over, an answer to the earlier request arriving late is dropped and never shown in the new conversation.
- Requirement detail RD-99: The reply is read from api/runs/<run id>/events, with the run id percent-escaped in the path, and grows as it streams until RUN_FINISHED; events after that are ignored. Each piece is placed by its offset counted in UTF-16 units (a surrogate pair counts as two), text already shown is not repeated, and a piece that leaves a gap is ignored. A stream that ends before RUN_FINISHED says "The reply stopped coming. Open in Browser to see the rest."
- Requirement detail RD-100: How a request ended is shown under the reply. A request that needs approval, whether at sending or mid-stream, ends the reply and points to the browser. A failed or refused run shows its reason, or "AMATE could not finish this request." when there is none. A stopped run keeps the part of the reply already shown and says it stopped, also when nothing was said. A request merged into one still running is shown as an error pointing to the browser, no stream is opened and the typed text stays.
- Requirement detail RD-101: Stop sends an abort signal for the run (POST api/runs/<run id>/signal with kind abort). Closing the panel or starting over only stops reading the stream on the Mac and sends no signal, so the run goes on.
- Requirement detail RD-102: Open in Browser looks the conversation up by its thread in api/sessions/row and opens its page at /s/<id>. When the conversation is not listed (404), it opens the start page without showing an error.
- Requirement detail RD-103: The reply is shown with its inline Markdown, keeping only https links. Copy (Shift-Command-C) is offered only once the reply has stopped coming and has text; it puts the reply's text as the panel shows it, without the Markdown marks, on the clipboard as plain text only, replacing whatever was there.
- Requirement detail RD-109: The request panel is 600 points wide and takes the height of its content, rounded to a whole point, keeping its top edge in place. A change of less than half a point leaves the frame alone, and only the latest requested height is applied, after layout rather than during it.

## SC-051 画面を選ぶ OS の窓
- Page: https://docs.amate.ai/apple/requirements/#sc-SC-051
- Kind: 画面. Parent: SC-050 (一言で頼む入力欄)
- Shown when: 入力欄の窓のボタンを押したとき。見せたい窓だけを本人が選ぶ
- Operations: A-026 (画面の写し（本人が選んだ窓か画面） / 撮る)
- Source: `AmateMac/ScreenPicker.swift:14`
- Promises: PRM-92 (RD-92), PRM-108 (RD-108), PRM-142 (RD-142)
- Requirement detail RD-92: For a screen picture, the app takes only the window or display the person chooses in the system's picker; it does not list or read other windows to make one.
- Requirement detail RD-108: A picture of the screen is captured with its longest side at most 2,000 pixels and kept as a JPEG within the limits of RD-91. It is attached as screen-N.jpg, numbers not reused, counting toward the 10 files. When it cannot be taken, "The picture of the screen could not be taken." is shown. A picture that arrives after the request was started over is dropped.
- Requirement detail RD-142: While the screen picker is open, the request panel steps aside, so it neither covers the picker nor shows in a picture of the screen, and it comes back however the picker ends, cancelling included. Asking for a screen picture again while the picker is open does nothing.
