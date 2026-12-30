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
- From rows: A-001, X-02, SC-002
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
- From rows: D-004, A-017, A-018, SC-038
- Promises: PRM-74

## RD-75
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-75
- Text: The app registers the qm and qm-desktop URL schemes only to receive the answer of a sign-in or a connection it started itself in the browser sheet. A link with these schemes opened from elsewhere is not acted on, and the app declares no universal links.
- From rows: A-001, X-05
- Promises: PRM-75

## RD-76
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-76
- Text: To connect an app or Slack, the app opens only HTTPS authorization pages on connect.composio.dev or app.composio.dev. It takes the answer only from qm://connection/callback with the state it sent, and returns only to the workspace's own pages (/, /settings, /keychain or a conversation).
- From rows: X-05, SC-042, SC-043
- Promises: PRM-76

## RD-77
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-77
- Text: Tapping an AMATE notice opens the conversation it names. A notice about the conversation already open on the screen is not shown as a banner.
- From rows: A-007, A-006
- Promises: PRM-77

## RD-78
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-78
- Text: The logos of apps that can be connected are fetched straight from the device, only from https://logos.composio.dev/api/<name> and without the portal session. Any other logo address is not fetched.
- From rows: X-06, SC-043
- Promises: PRM-78

## RD-79
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-79
- Text: A live voice call sends the microphone audio from the device straight to OpenAI over WebRTC. The app holds no OpenAI key: AMATE passes on the connection offer and answer (/api/voice/sessions).
- From rows: A-019, X-04, SC-015, SC-047
- Promises: PRM-79

## RD-80
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-80
- Text: The app asks for permission to show notifications, and registers with APNs, only when AMATE reports that the person may receive notices (the push permission). The device's notification token is sent only to AMATE.
- From rows: A-016, X-03
- Promises: PRM-80

## RD-81
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-81
- Text: A workspace address must be an HTTPS origin with no path, user name, password, query or fragment. Plain HTTP is accepted only in development builds, and only for local and private-network hosts.
- From rows: A-003, ST-004, SC-004, SC-008, SC-010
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
- From rows: A-019, SC-047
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
- Text: For a screen picture, the app takes only the window or display the person chooses in the system's picker; it does not list or read other windows to make one.
- From rows: A-026, SC-051
- Promises: PRM-92

## RD-93
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-93
- Text: When the agent ends its turn without a reply (finish_silently or stay_silent), the conversation shows neither the call nor its result, and the call is not counted with the tools it used. The other tools' rows stay as they are.
- From rows: A-010, SC-011
- Promises: PRM-93

## RD-94
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-94
- Text: Signing in from the welcome window opens the browser; the sign-in code it returns is redeemed for the portal_session cookie, which is kept in the Keychain, and the menu then shows the person's display name, or the user id when there is none. Cancelling the browser returns to signed out without an error; a browser failure shows its error. Started without a saved session, the app stays signed out and asks the server nothing.
- From rows: A-020, SC-049
- Promises: PRM-94

## RD-95
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-95
- Text: A 401 from /me or from the reply stream signs the person out and deletes the session from the Keychain. Sign Out drops the session the same way and forgets the open quick conversation, so the next request starts a new one.
- From rows: A-021, X-01
- Promises: PRM-95

## RD-96
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-96
- Text: When another app already holds the chosen shortcut, the menu says so, naming the keys and asking the person to choose another shortcut; any other registration error names the keys and the error number. Choosing a shortcut that registers clears the message.
- From rows: A-022, ST-014
- Promises: PRM-96

## RD-97
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-97
- Text: Services > Ask AMATE always keeps the selected text for the request. Signed in, it opens the request panel; signed out, it shows the welcome window of RD-87, and the text waits for the panel that opens after signing in.
- From rows: A-024, SC-049, SC-050
- Promises: PRM-97

## RD-98
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-98
- Text: A request is sent only after /me names the person; if that lookup fails, the error is shown, nothing is posted and the typed text stays. Text typed while a request is being sent stays in the field. After Start Over, an answer to the earlier request arriving late is dropped and never shown in the new conversation.
- From rows: SC-050, X-01
- Promises: PRM-98

## RD-99
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-99
- Text: The reply is read from api/runs/<run id>/events, with the run id percent-escaped in the path, and grows as it streams until RUN_FINISHED; events after that are ignored. Each piece is placed by its offset counted in UTF-16 units (a surrogate pair counts as two), text already shown is not repeated, and a piece that leaves a gap is ignored. A stream that ends before RUN_FINISHED says "The reply stopped coming. Open in Browser to see the rest."
- From rows: SC-050
- Promises: PRM-99

## RD-100
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-100
- Text: How a request ended is shown under the reply. A request that needs approval, whether at sending or mid-stream, ends the reply and points to the browser. A failed or refused run shows its reason, or "AMATE could not finish this request." when there is none. A stopped run keeps the part of the reply already shown and says it stopped, also when nothing was said. A request merged into one still running is shown as an error pointing to the browser, no stream is opened and the typed text stays.
- From rows: SC-050
- Promises: PRM-100

## RD-101
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-101
- Text: Stop sends an abort signal for the run (POST api/runs/<run id>/signal with kind abort). Closing the panel or starting over only stops reading the stream on the Mac and sends no signal, so the run goes on.
- From rows: SC-050
- Promises: PRM-101

## RD-102
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-102
- Text: Open in Browser looks the conversation up by its thread in api/sessions/row and opens its page at /s/<id>. When the conversation is not listed (404), it opens the start page without showing an error.
- From rows: SC-050
- Promises: PRM-102

## RD-103
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-103
- Text: The reply is shown with its inline Markdown, keeping only https links. Copy (Shift-Command-C) is offered only once the reply has stopped coming and has text; it puts the reply's text as the panel shows it, without the Markdown marks, on the clipboard as plain text only, replacing whatever was there.
- From rows: A-025, SC-050
- Promises: PRM-103

## RD-104
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-104
- Text: Copy as Table is offered only when the reply holds a Markdown table outside code blocks (``` or ~~~). It copies only the tables, cells separated by tabs, without the text around them or the alignment row; two tables are separated by an empty line. Rows are read with or without outer pipes; short rows are padded so columns stay in line. In a cell, \| becomes |, tabs and <br> become spaces, and Markdown marks are removed as the reply shows them.
- From rows: A-025
- Promises: PRM-104

## RD-105
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-105
- Text: In a copied table, a cell that a spreadsheet would take as a formula, one starting with = or @, or with + or - not followed by a number, gets a leading apostrophe so it stays text. Numbers such as +1, -5, +1,000 and -12.5% are left as they are.
- From rows: A-025
- Promises: PRM-105

## RD-106
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-106
- Text: Each attached image is uploaded first to api/blobs under its SHA-256, and only then is the request sent naming it. If the server reports a size other than what was sent, no request is sent, "AMATE did not receive the whole image. Try again." is shown, and the images and text stay. Starting over during an upload sends no request. Send waits until images still being prepared are ready, and an image added while a request is being sent waits for the next request.
- From rows: A-023, A-026
- Promises: PRM-106

## RD-107
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-107
- Text: Command-V in the panel pastes images whatever Caps Lock or the function key add, but not with Shift, Option or Control. It attaches copied image files, and image data only when the clipboard holds no text, so pasting text still goes to the field. What cannot be attached is said: data that is not an image ("This could not be attached as an image."), an image file that cannot be read ("This file could not be read."), and a dropped item that is not an image ("Only images can be attached.").
- From rows: A-023
- Promises: PRM-107

## RD-108
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-108
- Text: A picture of the screen is captured with its longest side at most 2,000 pixels and kept as a JPEG within the limits of RD-91. It is attached as screen-N.jpg, numbers not reused, counting toward the 10 files. When it cannot be taken, "The picture of the screen could not be taken." is shown. A picture that arrives after the request was started over is dropped.
- From rows: A-026, SC-051
- Promises: PRM-108

## RD-109
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-109
- Text: The request panel is 600 points wide and takes the height of its content, rounded to a whole point, keeping its top edge in place. A change of less than half a point leaves the frame alone, and only the latest requested height is applied, after layout rather than during it.
- From rows: SC-050
- Promises: PRM-109

## RD-110
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-110
- Text: The Mac app offers the AMATE Desk reading tool (ui__mac_desk_read, 60-second timeout) with a request only when AMATE Desk is ready, not paused, has its settings saved and lists at least one app, and only when this Mac's journal of steps is open and not full. The tool's app argument takes only the listed apps' bundle IDs.
- From rows: A-027, X-07
- Promises: PRM-110

## RD-111
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-111
- Text: The tool's description names this Mac by its computer name in double quotes (a double quote in the name becomes a single quote), lists each app as "Name (bundle ID)", tells the AI to use step list to learn which apps are running, and stays within 2,000 characters.
- From rows: A-027
- Promises: PRM-111

## RD-112
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-112
- Text: A call's arguments must match the tool's schema: step is required and is one of list, look, scroll and choose; no other keys; a reading step names an app and list names none. Any other call is answered as refused without reaching AMATE Desk or the journal. The step's deadline is set by the Mac app, 45 seconds after the call is seen, not taken from the arguments.
- From rows: A-027
- Promises: PRM-112

## RD-113
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-113
- Text: A call is answered only in a run whose request this Mac sent with the tool, for five minutes from sending, once per call ID, and only for the name ui__mac_desk_read. Other runs' calls are refused, a request merged into another run takes no step, and calls to the server's own tools are left alone.
- From rows: A-027
- Promises: PRM-113

## RD-114
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-114
- Text: Once a step in a run ends stopped, timed out or failed, or a message is inserted into the run, every later call in that run is refused without reaching AMATE Desk.
- From rows: A-027, X-07
- Promises: PRM-114

## RD-115
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-115
- Text: The Mac app reads a call from the run's event stream, whether its arguments come with the start event, inside a retried call, or as argument deltas up to the end event, and sends the answer to the run's signal as a client_result carrying only the call ID and the result.
- From rows: A-027, X-01
- Promises: PRM-115

## RD-116
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-116
- Text: Each step is written to the journal before AMATE Desk runs it and again before its answer is sent. Without a journal, or when the before line cannot be written, the call is refused and nothing runs. When the after line cannot be written, the result is withheld, the step is answered as failed and the run ends.
- From rows: A-027
- Promises: PRM-116

## RD-117
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-117
- Text: Each journal line carries the hash of the line before it, the Mac's name and an ID for this launch. A journal whose last line is unfinished, unreadable or out of chain is not opened. At launch, a step with a before line but no after line gets an unknown line. Once the journal holds 1,000 lines, no further step is written or run.
- From rows: A-028, A-027
- Promises: PRM-117

## RD-118
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-118
- Text: For the element a step touches, the journal keeps only its role and its first quoted name, never its value, description, placeholder or URL. When the element's ID appears on two lines, or not at all, nothing is kept.
- From rows: A-027
- Promises: PRM-118

## RD-119
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-119
- Text: Step list is answered on this Mac without asking AMATE Desk to take a step: it names only the listed apps that are running now, and is written to the journal with no app. While AMATE Desk is paused, list is refused without reading the running apps, and the run goes on.
- From rows: A-027
- Promises: PRM-119

## RD-120
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-120
- Text: The menu bar menu shows AMATE Desk's state as not installed, installed but not answering, needs setting up (accessibility or screen recording missing), or ready; then when it was last checked and why it is not offered; then Check AMATE Desk, which shows that a check is running until every check ends, and keeps the newest answer.
- From rows: A-030, SC-048, X-07
- Promises: PRM-120

## RD-121
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-121
- Text: AMATE Desk starts its desk program only with the commands permissions and serve, so everything it runs only reads. It never asks the program to prompt for permissions and does not use Input Monitoring.
- From rows: A-031, D-006
- Promises: PRM-121

## RD-122
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-122
- Text: AMATE Desk takes only three kinds of step: a look, a scroll, or a choice followed by a look. Each step needs its fields and an element from the latest look, and a look always returns the whole tree. A scroll applies only to a container; a choice applies only to a row, cell, tab or disclosure triangle, and is refused when the row is inside a web page, too deep, partly left out, holds a control or anything but text and pictures, or takes a value itself. An ID that appears on two lines is neither chosen nor scrolled, and a line break in the path stays inside the one command line.
- From rows: A-031
- Promises: PRM-122

## RD-123
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-123
- Text: AMATE Desk reads only an app on the person's list, and only while that app runs from its listed path with the bundle ID it has now. AMATE itself, AMATE Desk, Finder, Terminal, password managers and similar apps can never be listed. Browsers, Mail, Messages and similar apps are listed only after a warning. An app without a bundle ID cannot be listed. Without a settings file nothing is listed and nothing is paused.
- From rows: A-031, A-032, D-006, SC-053, SC-054
- Promises: PRM-123

## RD-124
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-124
- Text: Control-Option-Command-period, the Stop Reading button of the indicator and the Stop Reading item of the Desk menu all end the running step and pause AMATE Desk. The pause holds in memory even when it cannot be saved, and a stop neither waits for the settings file's lock nor overwrites another writer's change. The pause ends only from the AMATE Desk window or menu, and a stop that comes during a resume keeps the pause. The stop key needs no Accessibility or Input Monitoring; if it cannot be set, the menu does not show it.
- From rows: A-034, A-035, D-006
- Promises: PRM-124

## RD-125
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-125
- Text: While AMATE Desk reads an app, a small window in the top right corner says AMATE is reading that app and offers Stop Reading; it goes away when the step ends. It has no setting to hide it and is left out of screen pictures.
- From rows: A-031, SC-055
- Promises: PRM-125

## RD-126
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-126
- Text: A settings file that cannot be read or is damaged counts as paused with nothing listed. A damaged file is moved aside as .damaged before the next change, and a file that cannot be read for permission is left where it is and the change fails. A removal from the list that cannot be saved is undone in the window and the person is told that the change could not be saved.
- From rows: A-033, A-034, D-006
- Promises: PRM-126

## RD-127
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-127
- Text: AMATE Desk runs one step at a time. A step ends when its deadline comes, and the deadline is cut to at most 30 seconds from the start. It also ends when the connection that sent it closes, but not when another connection closes. A step is refused when it starts past its deadline or while the screen is locked. A reply meant for another step is never taken.
- From rows: A-031
- Promises: PRM-127

## RD-128
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-128
- Text: AMATE Desk accepts a connection only from AMATE signed by the same team, and AMATE accepts only AMATE Desk signed by the same team. The service sits in the app group of AMATE, and without a team there is no listener at all.
- From rows: A-031, A-036
- Promises: PRM-128

## RD-129
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-129
- Text: AMATE Desk is ready only when the link version matches, Accessibility and Screen Recording are allowed and it is allowed to run in the background, which needs it to be in an Applications folder. Its menu says in words whether each is allowed, shows only the background line when the permissions could not be read, and shows the hint to ask for permissions only when one is missing.
- From rows: A-036, A-037, SC-052
- Promises: PRM-129

## RD-130
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-130
- Text: The menu bar menu offers Stop AMATE Desk Reading only while AMATE Desk is ready. Choosing it asks AMATE Desk to stop and then checks AMATE Desk again, so the menu shows how it stands after the stop. Without a team nothing is asked, and the stop is not taken as done.
- From rows: A-029, SC-048, X-07
- Promises: PRM-130

## RD-131
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-131
- Text: When the device holds no workspace address of its own, AMATE calls https://app.amate.ai, the address the build setting gives. An address the person chose is used instead.
- From rows: ST-001
- Promises: PRM-131

## RD-132
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-132
- Text: The imported colors are applied only while the appearance setting is custom. With system, light, dark or nothing set, no imported palette is applied even when one is kept on the device.
- From rows: ST-005, A-004, SC-006, SC-046
- Promises: PRM-132

## RD-133
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-133
- Text: With Web only on, the conversation list shows only Web conversations and the list request carries surface=web. With it off, all conversations show and the request carries no surface.
- From rows: ST-006, A-005, SC-007, SC-046
- Promises: PRM-133

## RD-134
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-134
- Text: An imported theme is kept on the device and read back on the next start. Removing it deletes it, and a stored value that cannot be read counts as no theme.
- From rows: ST-009, A-013, A-014, SC-046
- Promises: PRM-134

## RD-135
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-135
- Text: The model picks are kept on the device per workspace address. Picks saved for one address come back for that address and do not appear for another.
- From rows: ST-010, A-015
- Promises: PRM-135

## RD-136
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-136
- Text: The More screen shows ten tiles to everyone: Talk to QM, Contexts, Files, Crons, Webhooks, Keychain, Apps, Memory, Skills and Settings. Inbox and Calendar are added only for a person with the inbox permission, and Loops only for one with the loops permission. The tiles sit under Your work, Automations and Tools and settings, in that order.
- From rows: SC-017, SC-022, SC-023, SC-024, SC-025, SC-026, SC-027, SC-028, SC-029, SC-030, SC-031, SC-032, SC-033, SC-034, SC-035, SC-036, SC-041
- Promises: PRM-136

## RD-137
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-137
- Text: A Debug build registers the device for the APNs development environment and a Release build for production. The environment is sent with the device token when the app registers for notices.
- From rows: ST-002
- Promises: PRM-137

## RD-138
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-138
- Text: The conversation list shows the workspace's conversations together with the drafts on the device whose thread the workspace does not list, newest activity first, with a draft that has no activity yet at the top. A draft with no text, no pending message and no attachment is not listed, and a listed draft is titled with the first 80 characters of its text.
- From rows: A-009, SC-003
- Promises: PRM-138

## RD-139
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-139
- Text: Reopening the app asks the workspace only when a sign-in is saved. When the workspace cannot be reached, the saved sign-in is kept and the could-not-connect view shows the error; a later retry that reaches the workspace clears it.
- From rows: SC-009
- Promises: PRM-139

## RD-140
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-140
- Text: A theme file of up to 2 MB is read. A larger file is refused with the message "Choose a theme file smaller than 2 MB."
- From rows: A-013
- Promises: PRM-140

## RD-141
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-141
- Text: On the Mac, the portal session and the list of signed-in workspaces are saved in and read from the data protection keychain, not the file-based keychain.
- From rows: A-020, A-021, D-001
- Promises: PRM-141

## RD-142
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-142
- Text: While the screen picker is open, the request panel steps aside, so it neither covers the picker nor shows in a picture of the screen, and it comes back however the picker ends, cancelling included. Asking for a screen picture again while the picker is open does nothing.
- From rows: A-026, SC-051
- Promises: PRM-142

## RD-143
- Page: https://docs.amate.ai/apple/requirements/#rd-RD-143
- Text: AMATE Desk carries no entitlement other than the App Group, and the desk program it runs carries none. Both run with the hardened runtime, so the microphone and camera stay closed.
- From rows: A-031, D-006
- Promises: PRM-143
