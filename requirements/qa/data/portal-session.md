# Data model: D-001 portal-session
- Page: https://docs.amate.ai/apple/requirements/#dm-D-001

- Kind: 端末の持ち物（Keychain）. Columns: 0. Primary key: (none)
- Shape: `portal-session: Keychain の generic password。service org.qm.portal-session、account は workspace の origin、値は portal_session の cookie。WhenUnlockedThisDeviceOnly`
- Operations that read or write it (sure): A-001 (portal の session（端末の Keychain の項目） / サインインする), A-002 (portal の session（端末の Keychain の項目） / サインアウトする), A-003 (workspace の origin（端末の UserDefaults の workspaceOrigin） / workspace を変える)
- Promises: PRM-66 (RD-66), PRM-70 (RD-70), PRM-141 (RD-141)
- Requirement detail RD-66: The portal session is kept only in the Keychain, as one item per workspace address, readable only while the device is unlocked and never carried to another device (WhenUnlockedThisDeviceOnly). It is not written to UserDefaults or to files.
- Requirement detail RD-70: The app sends the session only as the portal_session cookie, and only to the workspace address it signed in to. It keeps no cookie store and no response cache, and takes a new session only from a portal_session cookie in AMATE's answer.
- Requirement detail RD-141: On the Mac, the portal session and the list of signed-in workspaces are saved in and read from the data protection keychain, not the file-based keychain.
