# Objects × operations × permissions: AMATE Desk の読む一歩（AMATE Desk 自身・一覧の app）

## A-031 AMATE Desk の読む一歩（AMATE Desk 自身・一覧の app） × 読む・スクロール・選ぶ
- Page: https://docs.amate.ai/apple/requirements/#op-A-031
- Type: 取得. Operation: 読む・スクロール・選ぶ. Original name: observe / act. Via: 本人
- Permissions: サインイン前の人 可 / サインインした利用者 可 / 仕組み 該当しない
- Note: AMATE の頼みで 1 度に 1 歩だけ動く。止めた後・画面が閉じているとき・一覧に無い app・動いていない app・30 秒を超える一歩は断る。AMATE Desk 側の振る舞いで、AMATE for Mac の側の A-029・A-030 とは別
- Promises: PRM-121 (RD-121), PRM-122 (RD-122), PRM-123 (RD-123), PRM-125 (RD-125), PRM-127 (RD-127), PRM-128 (RD-128), PRM-143 (RD-143)
- Requirement detail RD-121: AMATE Desk starts its desk program only with the commands permissions and serve, so everything it runs only reads. It never asks the program to prompt for permissions and does not use Input Monitoring.
- Requirement detail RD-122: AMATE Desk takes only three kinds of step: a look, a scroll, or a choice followed by a look. Each step needs its fields and an element from the latest look, and a look always returns the whole tree. A scroll applies only to a container; a choice applies only to a row, cell, tab or disclosure triangle, and is refused when the row is inside a web page, too deep, partly left out, holds a control or anything but text and pictures, or takes a value itself. An ID that appears on two lines is neither chosen nor scrolled, and a line break in the path stays inside the one command line.
- Requirement detail RD-123: AMATE Desk reads only an app on the person's list, and only while that app runs from its listed path with the bundle ID it has now. AMATE itself, AMATE Desk, Finder, Terminal, password managers and similar apps can never be listed. Browsers, Mail, Messages and similar apps are listed only after a warning. An app without a bundle ID cannot be listed. Without a settings file nothing is listed and nothing is paused.
- Requirement detail RD-125: While AMATE Desk reads an app, a small window in the top right corner says AMATE is reading that app and offers Stop Reading; it goes away when the step ends. It has no setting to hide it and is left out of screen pictures.
- Requirement detail RD-127: AMATE Desk runs one step at a time. A step ends when its deadline comes, and the deadline is cut to at most 30 seconds from the start. It also ends when the connection that sent it closes, but not when another connection closes. A step is refused when it starts past its deadline or while the screen is locked. A reply meant for another step is never taken.
- Requirement detail RD-128: AMATE Desk accepts a connection only from AMATE signed by the same team, and AMATE accepts only AMATE Desk signed by the same team. The service sits in the app group of AMATE, and without a team there is no listener at all.
- Requirement detail RD-143: AMATE Desk carries no entitlement other than the App Group, and the desk program it runs carries none. Both run with the hardened runtime, so the microphone and camera stay closed.
