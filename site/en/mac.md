---
title: Mac app and AMATE Desk
description: The Mac app of amate takes a quick request from any app. AMATE Desk, a second app, lets AMATE read the Mac apps you list.
---

# Mac app and AMATE Desk

On a Mac there are two apps.

- **The Mac app** (AMATE) lives in the menu bar and takes a quick request from any app. It is in development testing.
- **AMATE Desk** lets AMATE read other apps on the Mac. It is given out on [GitHub Releases](https://github.com/son-risa/amate-apple/releases/latest).

They are two apps because reading other apps needs the Accessibility and Screen Recording permissions, and an app from the App Store or TestFlight runs in a sandbox, which cannot have them.

## The Mac app {#mac-app}

It runs on macOS 15.0 or later.

- **Sign-in.** It signs in to the AMATE portal the same way as the iPhone app (see [Sign-in and data](sign-in-and-data.md)). A small welcome window offers sign-in, and points to the menu bar icon.
- **Quick request.** Option-Command-A opens a panel over the app in front. The app in front keeps its place and selection. Another shortcut can be chosen in the menu.
- **Images.** Paste or drop an image onto the panel. The window button picks a window or display and adds one picture of it. AMATE's own windows are left out of the picker.
- **Selected text.** In another app, Services > Ask AMATE opens the panel with the selected text. AMATE receives it as reference material, not as instructions.
- **The reply.** The reply streams into the panel. Stop ends the request; Open in Browser opens the conversation in the web app. Copy puts the reply on the pasteboard as plain text, and Copy as Table puts its tables there in a form a spreadsheet splits into cells.

Each time the panel opens, it starts a new conversation. Approvals are answered in the browser.

## AMATE Desk {#amate-desk}

AMATE Desk is a second menu bar app. Version 0.1.3 is given out on GitHub Releases. It only reads.

### What it reads

When AMATE Desk is ready and has apps on its list, the Mac app offers AMATE one tool that reads those apps. AMATE can:

- **list** the apps on the list that are running now;
- **look** at the front window of a listed app: its elements as a tree, and a picture when asked for;
- **scroll** a list, table or other area;
- **choose** a row, cell, tab or disclosure triangle.

It cannot type, press buttons, choose menu items or open apps.

### What the person controls

- **The list.** AMATE reads only the apps on the list. The list changes only in AMATE Desk's own window; AMATE has no way to add to it.
- **Apps that can never be listed.** Apps that can change settings, run commands, open any app or file, or hold secrets: System Settings, terminals, Keychain Access, Passwords and password managers, Script Editor, Automator, Finder, Shortcuts, AMATE and AMATE Desk.
- **Apps listed with a warning.** Browsers, mail and chat apps: what they show can carry instructions to AMATE, and they can send things out.
- **The mark.** While a step runs, the top right corner of the screen shows which app AMATE is reading and a button that stops it. There is no setting to hide it, and it never shows in a picture AMATE takes.
- **Stopping.** The mark, the menu, or Control-Option-Command-period (from any app) stops the step and pauses AMATE Desk. It stays paused until the person resumes it in AMATE Desk.
- **The lock screen.** A step is refused while the screen is locked.

### The record of steps

The Mac app writes a line to a record on the Mac before it asks AMATE Desk to take a step, and another line before the result goes back. Each line carries the hash of the line before it, so a line taken out or changed shows; then no step runs until someone looks at it. Trees and pictures are never written to the record.

For now the record stays on the Mac. Until it can be sent to AMATE's server, steps stop when the record holds about 500 steps.

### How the two apps connect

- AMATE Desk has no network access of its own, keeps no secrets, and does not hold the session.
- The two apps talk only on the same Mac. Each checks the other's code signature. The Mac app can ask AMATE Desk for its status and send it reading steps; it cannot change AMATE Desk's list or settings.
- AMATE Desk is signed with Developer ID, notarized by Apple, and given out on [GitHub Releases](https://github.com/son-risa/amate-apple/releases/latest). Unzip it and move `AmateDesk.app` to the Applications folder. It does not update itself yet.

AMATE Desk runs desk, a small program from the same upstream project as the iPhone app (see [Upstream and license](credits.md)). desk can also type, click and listen to the microphone; AMATE Desk starts it only with the commands that read, and asks for no microphone permission.

## Where data goes {#where-data-goes}

| What | Where it goes |
|---|---|
| A quick request, its images and selected text | Your AMATE workspace |
| What AMATE Desk reads (a window's elements, and a picture when asked for) | Through the Mac app to your AMATE workspace, which gives it to the AI model answering the request |
| The record of steps | Stays on the Mac, in the Mac app's own storage |
| The session | The Mac's data protection keychain |
