# AMATE に出す要求の目録

`site/requirements/routes.ts` が Swift のコードから作る（手で直さない）。鍵は道だけで、method は書かない。
呼ぶ所は commit された上流の写し（`upstream/qm-ios/QM/`）と `Amate/` の行で、パッチが変える行は指さない。

| 道 | 呼ぶ所 |
|---|---|
| `/api/approvals/:id` | upstream/qm-ios/QM/RunActions.swift:20 |
| `/api/apps` | upstream/qm-ios/QM/NativeApps.swift:119 |
| `/api/apps/:id` | upstream/qm-ios/QM/NativeApps.swift:273, upstream/qm-ios/QM/SearchView.swift:307 |
| `/api/apps/:id/:id` | upstream/qm-ios/QM/NativeApps.swift:291 |
| `/api/apps/:id/archive` | upstream/qm-ios/QM/NativeApps.swift:261 |
| `/api/apps/:id/display-name` | upstream/qm-ios/QM/NativeApps.swift:232 |
| `/api/apps/:id/embed-ancestors` | upstream/qm-ios/QM/NativeApps.swift:239 |
| `/api/apps/:id/name` | upstream/qm-ios/QM/NativeApps.swift:248 |
| `/api/apps/:id/restore` | upstream/qm-ios/QM/NativeApps.swift:261 |
| `/api/apps/:id/share` | upstream/qm-ios/QM/NativeApps.swift:331 |
| `/api/blobs` | upstream/qm-ios/QM/APIClient.swift:180 |
| `/api/channel-header-pin` | upstream/qm-ios/QM/NativeContexts.swift:465, upstream/qm-ios/QM/NativeContexts.swift:516 |
| `/api/composio/authorize` | upstream/qm-ios/QM/NativeConnectedApps.swift:208 |
| `/api/composio/connections` | upstream/qm-ios/QM/NativeConnectedApps.swift:156 |
| `/api/composio/disconnect` | upstream/qm-ios/QM/NativeConnectedApps.swift:175 |
| `/api/composio/slack` | upstream/qm-ios/QM/NativeSettings.swift:460 |
| `/api/composio/slack/authorize` | upstream/qm-ios/QM/NativeSettings.swift:478 |
| `/api/composio/slack/complete` | upstream/qm-ios/QM/NativeSettings.swift:496 |
| `/api/composio/slack/reply` | upstream/qm-ios/QM/NativeConversationTools.swift:454 |
| `/api/composio/slack/reply-status` | upstream/qm-ios/QM/NativeConversationTools.swift:432 |
| `/api/composio/toolkits` | upstream/qm-ios/QM/NativeConnectedApps.swift:125 |
| `/api/connectors` | upstream/qm-ios/QM/NativeKeychain.swift:78 |
| `/api/connectors/:id/start` | upstream/qm-ios/QM/NativeKeychain.swift:103 |
| `/api/connectors/revoke` | upstream/qm-ios/QM/NativeKeychain.swift:239 |
| `/api/contexts` | upstream/qm-ios/QM/AppModel.swift:243, upstream/qm-ios/QM/NativeContexts.swift:61, upstream/qm-ios/QM/NativeFiles.swift:306, upstream/qm-ios/QM/NativeSkills.swift:68 |
| `/api/contexts/:id/ambient-policy` | upstream/qm-ios/QM/NativeContexts.swift:443 |
| `/api/crons` | upstream/qm-ios/QM/NativeCrons.swift:91 |
| `/api/crons/:id` | upstream/qm-ios/QM/NativeCrons.swift:111 |
| `/api/crons/:id/run` | upstream/qm-ios/QM/NativeInbox.swift:454 |
| `/api/crons/:id/runs` | upstream/qm-ios/QM/NativeCrons.swift:318 |
| `/api/dictation` | upstream/qm-ios/QM/APIClient.swift:131, upstream/qm-ios/QM/NativeDictation.swift:17 |
| `/api/directory/resolve` | upstream/qm-ios/QM/NativeSearchLoading.swift:39, upstream/qm-ios/QM/NativeSlackThread.swift:129 |
| `/api/files` | upstream/qm-ios/QM/NativeFiles.swift:84 |
| `/api/files/:id/content` | upstream/qm-ios/QM/FilePreview.swift:144 |
| `/api/files/upload` | upstream/qm-ios/QM/APIClient.swift:169 |
| `/api/inbox` | upstream/qm-ios/QM/NativeInbox.swift:173 |
| `/api/inbox/selection` | upstream/qm-ios/QM/NativeInbox.swift:248 |
| `/api/inbox/sent` | upstream/qm-ios/QM/NativeSentMail.swift:185 |
| `/api/inbox/sent-chat` | upstream/qm-ios/QM/NativeSentMail.swift:367 |
| `/api/inbox/sent/:id` | upstream/qm-ios/QM/NativeSentMail.swift:347 |
| `/api/inbox/sync-cron` | upstream/qm-ios/QM/NativeInbox.swift:238 |
| `/api/keychain/approvals/:id` | upstream/qm-ios/QM/NativeKeychain.swift:45 |
| `/api/keychain/credentials/:id` | upstream/qm-ios/QM/NativeKeychain.swift:313 |
| `/api/keychain/drops` | upstream/qm-ios/QM/NativeKeychain.swift:395 |
| `/api/keychain/grants/:id/revoke` | upstream/qm-ios/QM/NativeKeychain.swift:326 |
| `/api/keychain/overview` | upstream/qm-ios/QM/NativeKeychain.swift:79 |
| `/api/loops` | upstream/qm-ios/QM/NativeLoops.swift:141 |
| `/api/loops/:id` | upstream/qm-ios/QM/NativeLoops.swift:178 |
| `/api/loops/:id/autopilot` | upstream/qm-ios/QM/NativeLoops.swift:501 |
| `/api/loops/:id/fire` | upstream/qm-ios/QM/NativeLoops.swift:499 |
| `/api/loops/:id/ingestion` | upstream/qm-ios/QM/NativeLoops.swift:183 |
| `/api/loops/:id/ingestion/:id` | upstream/qm-ios/QM/NativeLoops.swift:418 |
| `/api/loops/:id/items/:id` | upstream/qm-ios/QM/NativeInbox.swift:486, upstream/qm-ios/QM/NativeLoops.swift:199 |
| `/api/loops/:id/items/:id/action` | upstream/qm-ios/QM/NativeInbox.swift:593 |
| `/api/loops/:id/items/:id/followup` | upstream/qm-ios/QM/NativeInbox.swift:593 |
| `/api/loops/:id/items/:id/image` | upstream/qm-ios/QM/NativeInbox.swift:909 |
| `/api/loops/:id/outputs/:id/decide` | upstream/qm-ios/QM/NativeInbox.swift:610 |
| `/api/loops/:id/triage/preview` | upstream/qm-ios/QM/NativeLoops.swift:217 |
| `/api/memory` | upstream/qm-ios/QM/NativeMemory.swift:32, upstream/qm-ios/QM/NativeMemory.swift:51 |
| `/api/playgrounds/:id` | upstream/qm-ios/QM/FilePreview.swift:380 |
| `/api/push/device` | upstream/qm-ios/QM/AppModel.swift:470, upstream/qm-ios/QM/PushNotifications.swift:67 |
| `/api/resources/search` | upstream/qm-ios/QM/SearchView.swift:140 |
| `/api/runs/:id` | upstream/qm-ios/QM/ChatModel.swift:735, upstream/qm-ios/QM/ChatModel.swift:1039, upstream/qm-ios/QM/NativeVoice.swift:726 |
| `/api/runs/:id/events` | upstream/qm-ios/QM/APIClient.swift:233 |
| `/api/runs/:id/input` | upstream/qm-ios/QM/QueuedRuns.swift:183 |
| `/api/runs/:id/signal` | upstream/qm-ios/QM/NativeVoice.swift:673, upstream/qm-ios/QM/QueuedRuns.swift:191, upstream/qm-ios/QM/RunActions.swift:30 |
| `/api/runs/:id/withdraw` | upstream/qm-ios/QM/QueuedRuns.swift:187 |
| `/api/runs/active` | upstream/qm-ios/QM/ChatModel.swift:471, upstream/qm-ios/QM/ChatModel.swift:698, upstream/qm-ios/QM/NativeAgentTrailModel.swift:202, upstream/qm-ios/QM/NativeVoice.swift:577, upstream/qm-ios/QM/NativeVoice.swift:622, upstream/qm-ios/QM/QueuedRuns.swift:95 |
| `/api/runtime-config` | upstream/qm-ios/QM/ChatModel.swift:286, upstream/qm-ios/QM/RuntimeControls.swift:200, upstream/qm-ios/QM/RuntimeControls.swift:222 |
| `/api/search` | upstream/qm-ios/QM/SearchView.swift:138 |
| `/api/sessions` | upstream/qm-ios/QM/AppModel.swift:239, upstream/qm-ios/QM/AppModel.swift:362, upstream/qm-ios/QM/ChatModel.swift:318, upstream/qm-ios/QM/NativeContexts.swift:78 |
| `/api/sessions/:id` | upstream/qm-ios/QM/AppModel.swift:414, upstream/qm-ios/QM/AppModel.swift:459, upstream/qm-ios/QM/ChatModel.swift:327, upstream/qm-ios/QM/ChatModel.swift:842, upstream/qm-ios/QM/ChatModel.swift:869, upstream/qm-ios/QM/NativeVoice.swift:582, upstream/qm-ios/QM/SearchView.swift:421 |
| `/api/sessions/:id/approvals` | upstream/qm-ios/QM/ChatModel.swift:485 |
| `/api/sessions/:id/background` | upstream/qm-ios/QM/NativeConversationTools.swift:286 |
| `/api/sessions/:id/background/:id/output` | upstream/qm-ios/QM/NativeConversationTools.swift:345 |
| `/api/sessions/:id/children` | upstream/qm-ios/QM/NativeAgentTrailModel.swift:177 |
| `/api/sessions/:id/detach` | upstream/qm-ios/QM/ChatModel.swift:786 |
| `/api/sessions/:id/expand` | upstream/qm-ios/QM/NativeConversationTools.swift:594 |
| `/api/sessions/:id/fork` | upstream/qm-ios/QM/ChatModel.swift:811, upstream/qm-ios/QM/NativeConversationTools.swift:557 |
| `/api/sessions/:id/goal/cancel` | upstream/qm-ios/QM/ChatModel.swift:770 |
| `/api/sessions/:id/items/:id` | upstream/qm-ios/QM/NativeActivity.swift:181 |
| `/api/sessions/:id/share` | upstream/qm-ios/QM/NativeConversationTools.swift:168 |
| `/api/sessions/:id/side-chats` | upstream/qm-ios/QM/NativeConversationTools.swift:582 |
| `/api/sessions/:id/swarm` | upstream/qm-ios/QM/NativeSwarm.swift:82, upstream/qm-ios/QM/NativeSwarm.swift:117 |
| `/api/sessions/row` | upstream/qm-ios/QM/ChatModel.swift:332, upstream/qm-ios/QM/ChatModel.swift:791, upstream/qm-ios/QM/PushNotifications.swift:84 |
| `/api/skills` | upstream/qm-ios/QM/NativeSkills.swift:67, upstream/qm-ios/QM/NativeSkills.swift:378, upstream/qm-ios/QM/NativeSkills.swift:455, upstream/qm-ios/QM/NativeSkills.swift:557 |
| `/api/skills/:id` | upstream/qm-ios/QM/NativeSkills.swift:266, upstream/qm-ios/QM/NativeSkills.swift:285, upstream/qm-ios/QM/NativeSkills.swift:378, upstream/qm-ios/QM/SearchView.swift:293 |
| `/api/skills/:id/restore` | upstream/qm-ios/QM/NativeSkills.swift:266 |
| `/api/suggested-activities` | upstream/qm-ios/QM/NativeSuggestedActivities.swift:25 |
| `/api/suggested-activities/dismiss` | upstream/qm-ios/QM/NativeSuggestedActivities.swift:48 |
| `/api/turn` | upstream/qm-ios/QM/ChatModel.swift:575, upstream/qm-ios/QM/NativeVoice.swift:639 |
| `/api/ui-state` | upstream/qm-ios/QM/NativeInbox.swift:151 |
| `/api/user-model-auth/account` | upstream/qm-ios/QM/NativeSettings.swift:55 |
| `/api/user-model-auth/api-key` | upstream/qm-ios/QM/NativeSettings.swift:375 |
| `/api/user-model-auth/chatgpt/poll` | upstream/qm-ios/QM/NativeSettings.swift:407 |
| `/api/user-model-auth/chatgpt/start` | upstream/qm-ios/QM/NativeSettings.swift:360 |
| `/api/user-model-auth/claude/complete` | upstream/qm-ios/QM/NativeSettings.swift:390 |
| `/api/user-model-auth/claude/start` | upstream/qm-ios/QM/NativeSettings.swift:353 |
| `/api/user-model-auth/disconnect` | upstream/qm-ios/QM/NativeSettings.swift:68 |
| `/api/user-model-auth/status` | upstream/qm-ios/QM/NativeSettings.swift:37, upstream/qm-ios/QM/NativeSettings.swift:69 |
| `/api/voice` | upstream/qm-ios/QM/NativeVoice.swift:195, upstream/qm-ios/QM/NativeVoice.swift:235 |
| `/api/voice/sessions` | upstream/qm-ios/QM/NativeVoice.swift:350 |
| `/api/webhooks` | upstream/qm-ios/QM/NativeWebhooks.swift:70, upstream/qm-ios/QM/NativeWebhooks.swift:104 |
| `/api/webhooks/:id/disable` | upstream/qm-ios/QM/NativeWebhooks.swift:87 |
| `/api/webhooks/:id/enable` | upstream/qm-ios/QM/NativeWebhooks.swift:87 |
| `/api/webhooks/:id/events` | upstream/qm-ios/QM/NativeWebhooks.swift:278 |
| `/auth/desktop` | upstream/qm-ios/QM/SignIn.swift:32 |
| `/auth/desktop/redeem` | upstream/qm-ios/QM/APIClient.swift:143 |
| `/drop/:id` | upstream/qm-ios/QM/NativeKeychain.swift:401 |
| `/me` | upstream/qm-ios/QM/AppModel.swift:248, upstream/qm-ios/QM/NativeVoice.swift:194 |
