# Requirement details (rules a test can turn red)

## RD-62
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-62
- Text: When AMATE answers with an error code instead of a sentence, the app does not show the bare code. A 404 not_found says the item is no longer available, and any other code falls back to the sentence for the status.
- From rows: X-01
- Promises: PRM-62

## RD-63
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-63
- Text: A sentence AMATE sends in an error answer, in English or Japanese, is shown as it is. For a status the app does not know, the message carries the status number and names AMATE, not QM.
- From rows: X-01
- Promises: PRM-63

## RD-64
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-64
- Text: Every request to AMATE carries Accept-Language in the language the app itself runs in, chosen from the app's languages (English and Japanese) in the order of the person's preferences.
- From rows: X-01, ST-007
- Promises: PRM-64

## RD-65
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-65
- Text: The app shows only the notices that carry a conversation (a sessionId or threadRef string). Any other notice, such as an old sign-in approval request, is not shown.
- From rows: A-006
- Promises: PRM-65

## RD-66
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-66
- Text: The portal session is kept only in the Keychain, as one item per workspace address, readable only while the device is unlocked and never carried to another device (WhenUnlockedThisDeviceOnly). It is not written to UserDefaults or to files.
- From rows: D-001, A-001
- Promises: PRM-66

## RD-67
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-67
- Text: When AMATE answers any request with 401, the app signs out at once: it drops the session, deletes it from the Keychain and goes back to the signed-out start. The only exception is the request that turns a sign-in code into a session.
- From rows: A-002, X-01
- Promises: PRM-67

## RD-68
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-68
- Text: Signing out asks AMATE to forget this device's notification token, deletes the account's drafts and saved attachments on the device, and deletes the session from the Keychain. Changing the workspace keeps the earlier workspace's sign-in and drafts on the device and only asks that workspace to forget this device's notification token. The earlier workspace is signed out in the same way as above from the list of signed-in workspaces.
- From rows: A-002, D-002, D-003
- Promises: PRM-68

## RD-69
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-69
- Text: Sign-in opens the workspace's sign-in page in a private browser session, so after signing out a passkey is asked for again instead of the browser's earlier sign-in being reused. The app takes the answer only from qm-desktop://auth/callback with exactly one state equal to the one it sent and exactly one non-empty code, and turns the code into a session with its own PKCE verifier (S256).
- From rows: A-001, X-02
- Promises: PRM-69

## RD-70
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-70
- Text: The app sends the session only as the portal_session cookie, and only to the workspace address it signed in to. It keeps no cookie store and no response cache, and takes a new session only from a portal_session cookie in AMATE's answer.
- From rows: X-01, D-001
- Promises: PRM-70

## RD-71
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-71
- Text: The app does not follow a redirect in an answer from AMATE. A redirect is treated as a failed request.
- From rows: X-01
- Promises: PRM-71

## RD-72
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-72
- Text: Drafts are saved per account with complete file protection, so they cannot be read while the device is locked, and their folder is left out of device backups. A draft that cannot be read is set aside, not overwritten.
- From rows: D-002, A-008
- Promises: PRM-72

## RD-73
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-73
- Text: Attachments waiting to be sent are saved per account with complete file protection and left out of device backups. When the signed-in account changes, saved attachments that no draft refers to are deleted.
- From rows: D-003, A-011, A-012
- Promises: PRM-73

## RD-74
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-74
- Text: Dictation recordings and copies of files opened for preview are temporary files with complete file protection. A recording is deleted once it has been turned into text or is cancelled, and a preview copy is deleted when the preview closes.
- From rows: D-004, A-017, A-018
- Promises: PRM-74

## RD-75
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-75
- Text: The app registers the qm and qm-desktop URL schemes only to receive the answer of a sign-in or a connection it started itself in the browser sheet. A link with these schemes opened from elsewhere is not acted on, and the app declares no universal links.
- From rows: A-001, X-05
- Promises: PRM-75

## RD-76
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-76
- Text: To connect an app or Slack, the app opens only HTTPS authorization pages on connect.composio.dev or app.composio.dev. It takes the answer only from qm://connection/callback with the state it sent, and returns only to the workspace's own pages (/, /settings, /keychain or a conversation).
- From rows: X-05
- Promises: PRM-76

## RD-77
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-77
- Text: Tapping an AMATE notice opens the conversation it names. A notice about the conversation already open on the screen is not shown as a banner.
- From rows: A-007, A-006
- Promises: PRM-77

## RD-78
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-78
- Text: The logos of apps that can be connected are fetched straight from the device, only from https://logos.composio.dev/api/<name> and without the portal session. Any other logo address is not fetched.
- From rows: X-06
- Promises: PRM-78

## RD-79
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-79
- Text: A live voice call sends the microphone audio from the device straight to OpenAI over WebRTC. The app holds no OpenAI key: AMATE passes on the connection offer and answer (/api/voice/sessions).
- From rows: A-019, X-04
- Promises: PRM-79

## RD-80
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-80
- Text: The app asks for permission to show notifications, and registers with APNs, only when AMATE reports that the person may receive notices (the push permission). The device's notification token is sent only to AMATE.
- From rows: A-016, X-03
- Promises: PRM-80

## RD-81
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-81
- Text: A workspace address must be an HTTPS origin with no path, user name, password, query or fragment. Plain HTTP is accepted only in development builds, and only for local and private-network hosts.
- From rows: A-003, ST-004
- Promises: PRM-81

## RD-82
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-82
- Text: The app adds no exception to the operating system's App Transport Security, so the system's HTTPS rules apply to every request the app makes through it.
- From rows: X-01, X-06
- Promises: PRM-82

## RD-83
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-83
- Text: Opening a conversation AMATE no longer has (404 not_found) shows a notice in the person's language that it is no longer available, without AMATE's bare code and without a retry button, and a button takes the person back to the conversation list.
- From rows: SC-012, SC-011
- Promises: PRM-83

## RD-84
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-84
- Text: The app asks for the microphone and the camera with a sentence in English and Japanese saying what it uses them for. The microphone sentence says that dictation recordings go to the workspace and are turned into text by OpenAI, and that live voice audio is sent while connected.
- From rows: ST-012, ST-013
- Promises: PRM-84

## RD-85
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-85
- Text: The app declares background modes only for audio and voip, which a live voice call needs to keep running as a CallKit call while the app is in the background.
- From rows: A-019
- Promises: PRM-85

## RD-86
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-86
- Text: On Mac, the app lives in the menu bar and has no Dock icon. Its menu shows the signed-in name and lets the person open the request panel, sign out and quit.
- From rows: SC-048, A-020
- Promises: PRM-86

## RD-87
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-87
- Text: When the app is opened again while it runs, or starts without a saved session, it shows a small window, because the menu bar icon can be out of sight.
- From rows: SC-049
- Promises: PRM-87

## RD-88
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-88
- Text: While the person is signed in, a shortcut, Option-Command-A unless the person picks another, opens the request panel in front of any app. Signed out, it shows the small window of RD-87 instead. The shortcut needs no Accessibility or Input Monitoring permission.
- From rows: SC-050, ST-014, A-022
- Promises: PRM-88

## RD-89
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-89
- Text: Each time the panel opens it starts a new conversation; what is typed while it stays open continues that conversation.
- From rows: SC-050
- Promises: PRM-89

## RD-90
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-90
- Text: Services > Ask AMATE hands text selected in another app to the panel as reference material, not as the request itself, up to 20,000 UTF-16 units.
- From rows: A-024
- Promises: PRM-90

## RD-91
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-91
- Text: Pasted or dropped images become JPEGs of at most 5,000,000 bytes with the longest side at most 2,000 pixels. Files over 50,000,000 bytes or images over 100,000,000 pixels are refused before they are decoded. One request takes at most 10 files.
- From rows: A-023
- Promises: PRM-91

## RD-92
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-92
- Text: A screen picture is taken only of the window or display the person chooses in the system's picker. The app does not list or read other windows itself.
- From rows: A-026, SC-051
- Promises: PRM-92

## RD-93
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-93
- Text: When the agent ends its turn without a reply (finish_silently or stay_silent), the conversation shows neither the call nor its result, and the call is not counted with the tools it used. The other tools' rows stay as they are.
- From rows: A-010, SC-011
- Promises: PRM-93
