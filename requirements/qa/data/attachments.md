# Data model: D-003 attachments
- Page: https://docs.amate.ai/apple/requirements/#dm-D-003

- Kind: 端末の持ち物（file）. Columns: 0. Primary key: (none)
- Shape: `attachments: Application Support/QMAttachments/。送る前の添付`
- Operations that read or write it (sure): A-002 (portal の session（端末の Keychain の項目） / サインアウトする), A-011 (添付（端末の file・D-003） / 追加), A-012 (添付（端末の file・D-003） / 削除)
- Promises: PRM-68 (RD-68), PRM-73 (RD-73)
- Requirement detail RD-68: Signing out asks AMATE to forget this device's notification token, deletes the account's drafts and saved attachments on the device, and deletes the session from the Keychain. Changing the workspace keeps the earlier workspace's sign-in and drafts on the device and only asks that workspace to forget this device's notification token. The earlier workspace is signed out in the same way as above from the list of signed-in workspaces.
- Requirement detail RD-73: Attachments waiting to be sent are saved per account with complete file protection and left out of device backups. When the signed-in account changes, saved attachments that no draft refers to are deleted.
