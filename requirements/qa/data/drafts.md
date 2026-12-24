# Data model: D-002 drafts
- Page: https://docs.amate.ai/apple/requirements/#dm-D-002

- Kind: 端末の持ち物（file）. Columns: 0. Primary key: (none)
- Shape: `drafts: Application Support/Drafts/<sha256(origin+user)>/<sha256(thread)>.json。文・inbox の下書き・runtime の選択`
- Operations that read or write it (sure): A-002 (portal の session（端末の Keychain の項目） / サインアウトする), A-008 (下書き（端末の file・D-002） / 更新), A-009 (下書き（端末の file・D-002） / 一覧), A-010 (下書き（端末の file・D-002） / 取得)
- Promises: PRM-68 (RD-68), PRM-72 (RD-72)
- Requirement detail RD-68: Signing out asks AMATE to forget this device's notification token, deletes the account's drafts and saved attachments on the device, and deletes the session from the Keychain. Changing the workspace keeps the earlier workspace's sign-in and drafts on the device and only asks that workspace to forget this device's notification token. The earlier workspace is signed out in the same way as above from the list of signed-in workspaces.
- Requirement detail RD-72: Drafts are saved per account with complete file protection, so they cannot be read while the device is locked, and their folder is left out of device backups. A draft that cannot be read is set aside, not overwritten.
