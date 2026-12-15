# データモデル: D-001 portal-session

- 種類: 端末の持ち物（Keychain）。欄の数: 0。主キー: 無し
- 形: `portal-session: Keychain の generic password。service org.qm.portal-session、account は workspace の origin、値は portal_session の cookie。WhenUnlockedThisDeviceOnly`
- 読み書きする操作（確か）: A-001（portal の session（端末の Keychain の項目） / サインインする）、A-002（portal の session（端末の Keychain の項目） / サインアウトする）、A-003（workspace の origin（端末の UserDefaults の workspaceOrigin） / workspace を変える）
- 約束: PRM-66（RD-66）、PRM-70（RD-70）
- 要件詳細 RD-66: portal の session は Keychain にだけ置く。workspace の address ごとに 1 つの項目にし、端末の鍵が開いている間だけ読め、ほかの端末へは移らない（WhenUnlockedThisDeviceOnly）。UserDefaults や file には書かない
- 要件詳細 RD-70: アプリは session を portal_session の cookie としてだけ、サインインした workspace の address にだけ送る。cookie の入れ物と応答の cache を持たず、新しい session は AMATE の答えの portal_session の cookie からだけ受け取る
