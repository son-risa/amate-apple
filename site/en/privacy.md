---
title: Privacy
description: What amate does with your data.
---

# Privacy

This page describes what the iPhone app itself does with your data. For the Mac app, see [Mac app and AMATE Desk](mac.md#where-data-goes).
It starts from [qm's privacy policy for iOS](https://github.com/yc-software/qm/blob/main/ios/PRIVACY.md) and lists where amate differs.
How your data is kept on the workspace is decided by the workspace's operator.

## In short

- The app has no analytics, advertising or tracking.
- What you write and attach goes to your AMATE workspace.
- A live voice call connects the device directly to OpenAI.
- Dictation recordings go to the workspace, which sends them to OpenAI to be turned into text.
- When the workspace allows notifications, the device's notification token goes to the workspace.

## The same as qm

These parts of qm's policy hold for amate as they are:

- What the app sends to the workspace: sign-in, conversations, attachments, credentials you enter, and the time zone.
- Live voice and dictation.
- Images the workspace points to.
- What the app keeps on the device, and what signing out removes.
- The app sends nothing to its publisher. Apple may share crash reports and TestFlight feedback with developers, under Apple's policy.
- The app does not sell your data or share it for advertising.

## Where amate differs

| Topic | qm | amate |
|---|---|---|
| Workspace | Set by whoever builds the app | The AMATE portal at `https://app.amate.ai`. You can switch to another https address. |
| Sign-in sheet | Shares cookies with Safari | Uses a private browser session. It does not share cookies with Safari. Connecting an app still uses the shared session. |
| Notifications | Not described | When the workspace allows it, the app asks for permission and sends the device's notification token to the workspace. Signing out asks the workspace to remove it. |
| Language | iOS adds your language preference to requests | Every request to the workspace carries the language the app runs in (English or Japanese). |
| Dictation notice | Shown only on the voice screen | Also shown under the message field. |

## Permissions

The app asks for a permission when you first use the feature that needs it.

- **Microphone:** dictation and live voice.
- **Camera:** taking a photo to attach.
- **Notifications:** AMATE's reply notifications, when the workspace allows them.

You can withdraw any of these in the iOS Settings app.
The app does not ask for your location, contacts, calendars or full photo library.

## Questions

Questions about the app can be raised as an issue at <https://github.com/son-risa/amate-apple/issues>.
Do not put personal information in a public issue.
For data held by the workspace, contact the workspace's operator.
