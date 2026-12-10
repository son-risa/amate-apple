---
title: Sign-in and data
description: How amate signs in, what it keeps on the device, and where data goes.
---

# Sign-in and data

This page describes the iPhone app. The Mac app signs in the same way; what it sends is on [Mac app and AMATE Desk](mac.md#where-data-goes).

## Sign-in

You sign in on the AMATE portal's own sign-in page.

1. The app opens the portal's sign-in page in a system browser sheet.
2. The portal signs you in with a passkey. The portal uses [rust-idp](https://github.com/son-risa/rust-idp) for this.
3. The portal returns to the app with a code.
4. The app exchanges the code for a portal session. The exchange uses PKCE, so only the app that started the sign-in can use the code.
5. The app keeps the session in the device keychain.

- The app never sees your passkey.
- The app does not talk to rust-idp directly.
- The sign-in sheet is a private browser session. After you sign out, signing in again asks for your passkey.
- The session has no refresh token. When the portal answers that the session is no longer valid, the app signs you out.

## Signing out

Signing out does these, in order:

1. It asks the workspace to stop notifications to this device.
2. It deletes the drafts for this account from the device.
3. It deletes the session from the device keychain.

Signing out does not end the session on the portal.

## What stays on the device

| What | Where | When it is removed |
|---|---|---|
| The portal session | The device keychain, available on this device only | When you sign out |
| Unsent drafts | The app's own storage, protected while the device is locked, not backed up | When you sign out |
| Attachments not yet sent | The app's own storage, protected, not backed up | When you change account |
| Recordings, previews and files being uploaded | Temporary storage | When they are no longer needed, or when iOS clears temporary storage |
| Settings: workspace address, appearance, theme, model choices | The app's settings | When you delete the app |

The app does not keep your conversation history.
It loads conversations from the workspace when you open them.

## Where data goes

| Destination | What it receives |
|---|---|
| Your AMATE workspace (`https://app.amate.ai` unless you change it) | Everything you do in the app: messages, attachments, settings, credentials you enter, and the device's notification token |
| OpenAI | During a live voice call, your microphone audio and the text to read aloud. The device connects to OpenAI directly. |
| OpenAI, through the workspace | Dictation recordings. The app sends them to the workspace, and the workspace sends them to OpenAI. |
| Apple Push Notification service | Apple delivers AMATE's notifications to the device. |
| Image hosts | Profile pictures from addresses the workspace gives, and app logos from `logos.composio.dev`. These requests carry no session and no content. |
| Pages you open | Sign-in, connecting an app or account, and links open in a browser. Those sites have their own policies. |

Every request to the workspace carries the app's language (English or Japanese), so the workspace can answer in it.
