#!/usr/bin/env python3
"""Fake API server for the iOS UI tests on the simulator.

Serves JSON that the Swift Decodable types in Generated/qm/QM decode. Each route notes the
type it is decoded as (file:type). Timestamps are milliseconds since the epoch, as the app
divides them by 1000 everywhere (e.g. NativeActivity.swift, NativeFiles.swift).

    python3 scripts/fake-qm-server.py --port 8765 --log <path>
"""

import argparse
import json
import re
import sys
import threading
import time
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, unquote, urlsplit

USER = "alex.kim"
PERSONAL = f"personal:{USER}"
PROJECT_SCOPE = "project:launch-plan"
CHANNEL_SCOPE = "channel:C01EXAMPLE"
GROUP_SCOPE = "group:G01EXAMPLE"

NOW = int(time.time() * 1000)
MIN = 60_000
HOUR = 60 * MIN
DAY = 24 * HOUR

LOCK = threading.Lock()
LOG_FILE = None


def ago(ms):
    return NOW - ms


def log(line):
    print(line, file=sys.stderr, flush=True)
    if LOG_FILE:
        with LOCK, open(LOG_FILE, "a", encoding="utf-8") as f:
            f.write(line + "\n")


# --- Conversations (Models.swift:Conversation) ---------------------------------------------

def conversation(id, title, scope=PERSONAL, surface="web", minutes_ago=5, **extra):
    if surface == "web":
        thread = f"web:{USER}:{id}"
        can_continue = True
    else:
        thread = f"ch:C01EXAMPLE:{1_700_000_000 + minutes_ago}.000100"
        # Slack threads are read-only in the app unless canContinue is true.
        can_continue = False
    row = {
        "id": id,
        "scopeId": scope,
        "threadRef": thread,
        "surface": surface,
        "canContinue": can_continue,
        "title": title,
        "lastActivityAt": ago(minutes_ago * MIN),
        "working": False,
        "awaitingInput": False,
        "pinned": False,
        "archived": False,
        "unread": False,
    }
    if scope == CHANNEL_SCOPE:
        row["channelName"] = "product-launch"
    row.update(extra)
    return row


SESSIONS = [
    conversation("s-quarterly", "Quarterly planning notes", minutes_ago=3, pinned=True),
    conversation("s-travel", "Conference travel checklist", minutes_ago=40, unread=True),
    conversation(
        "s-launch", "Launch announcement draft", scope=CHANNEL_SCOPE, surface="slack",
        minutes_ago=90),
    conversation("s-hiring", "Interview question bank", scope=PROJECT_SCOPE, minutes_ago=300),
    conversation(
        "s-budget", "Team offsite budget", scope=GROUP_SCOPE, surface="slack",
        minutes_ago=1500, awaitingInput=True),
    # Still listed, but the user was removed from its project: the server answers 404 not_found.
    conversation("s-gone", "Removed project thread", scope=PROJECT_SCOPE, minutes_ago=2000),
]
ARCHIVED = [
    conversation("s-old-survey", "Customer survey summary", minutes_ago=9000, archived=True),
    conversation("s-old-retro", "Sprint retro themes", minutes_ago=12000, archived=True),
]

EXCHANGES = {
    "s-quarterly": [
        ("Can you summarize the main goals from last week's planning meeting?",
         "Sure. The three main goals were:\n\n1. Ship the onboarding redesign by the end of "
         "the quarter.\n2. Reduce support response time to under four hours.\n3. Start "
         "the pilot with two partner teams."),
        ("Which of those is most at risk?",
         "The partner pilot is most at risk. Both teams are still waiting on the data "
         "sharing agreement, and the review usually takes two to three weeks."),
        ("Draft a short note to the team about that.",
         "Here is a draft:\n\n> Quick update on the partner pilot: we are still waiting on "
         "the data sharing agreement. I will follow up with legal this week and share a "
         "revised timeline by Friday."),
    ],
    "s-travel": [
        ("What do I still need to book for the conference in March?",
         "You have the flight booked. You still need a hotel near the venue and a "
         "registration pass. Early registration closes on February 15."),
        ("Remind me what the per diem is.",
         "The travel policy lists a per diem of 75 dollars for meals, and lodging up to "
         "250 dollars per night in major cities."),
    ],
    "s-launch": [
        ("Can you tighten the first paragraph of the announcement?",
         "Here is a tighter version:\n\nToday we are launching shared workspaces, so your "
         "team can plan, write, and review together in one place."),
        ("Looks good. Add a line about availability.",
         "Added: Shared workspaces are available today on all paid plans."),
    ],
    "s-hiring": [
        ("Suggest three questions for a product designer interview.",
         "1. Walk me through a design decision you changed after user research.\n2. How do "
         "you balance consistency with a new idea?\n3. Tell me about a project that did not "
         "go as planned."),
        ("Add one about collaboration with engineers.",
         "4. Describe how you work with engineers when a design is hard to build."),
    ],
    "s-budget": [
        ("How much is left in the offsite budget?",
         "About 3,200 dollars remains after the venue deposit and catering estimate."),
        ("Can we add a team dinner?",
         "Yes. A dinner for twelve at around 60 dollars per person would leave roughly "
         "2,480 dollars."),
    ],
    "s-old-survey": [
        ("Summarize the survey responses.",
         "Most respondents liked the new search, and the top request was offline access."),
    ],
    "s-old-retro": [
        ("What themes came up in the retro?",
         "Three themes: clearer ownership of bugs, fewer meetings on Wednesdays, and "
         "earlier design reviews."),
    ],
}


def build_items(session_id):
    # Models.swift:Transcript.items -> Item.swift:Item. "kind" picks the presentation role.
    items = []
    seq = 1
    start = ago(2 * HOUR)
    for turn, (prompt, reply) in enumerate(EXCHANGES.get(session_id, [])):
        turn_id = f"run-{session_id}-{turn + 1}"
        items.append({
            "kind": "UserMessage", "sessionId": session_id, "seq": seq,
            "createdAt": start + seq * MIN, "turnId": turn_id, "text": prompt,
            "body": {"name": "Alex Kim", "speakerId": USER},
        })
        seq += 1
        items.append({
            "kind": "AgentMessage", "sessionId": session_id, "seq": seq,
            "createdAt": start + seq * MIN, "turnId": turn_id, "text": reply, "body": {},
        })
        seq += 1
    return items


ITEMS = {sid: build_items(sid) for sid in EXCHANGES}


def all_sessions():
    return SESSIONS + ARCHIVED


def find_session(id=None, thread=None):
    for row in all_sessions():
        if (id and row["id"] == id) or (thread and row["threadRef"] == thread):
            return row
    return None


# --- Workspace data ------------------------------------------------------------------------

IDENTITY = {  # Models.swift:Identity
    "user": USER,
    "companyName": "Example Workspace",
    "displayName": "Alex Kim",
    "permissions": ["inbox", "loops"],
    "suggestedActivities": [  # Models.swift:SuggestedActivity
        {"id": "sa-1", "title": "Plan my week", "prompt": "Help me plan my week.",
         "icon": "calendar"},
        {"id": "sa-2", "title": "Catch up on email", "prompt": "Summarize my unread email.",
         "icon": "envelope"},
        {"id": "sa-3", "title": "Draft a status update",
         "prompt": "Draft a status update for my team.", "icon": "doc.text"},
    ],
    "suggestedActivitiesGeneration": False,
}

MEMBERS = [
    {"principalId": USER, "displayName": "Alex Kim", "viaChannel": False},
    {"principalId": "jordan.lee", "displayName": "Jordan Lee", "viaChannel": False},
    {"principalId": "sam.patel", "displayName": "Sam Patel", "viaChannel": True},
]

PROJECT = {  # the app no longer reads projects (qm cca4ad07e)
    "id": "launch-plan",
    "name": "Launch plan",
    "ownerId": USER,
    "memberIds": [m["principalId"] for m in MEMBERS],
    "scopeId": PROJECT_SCOPE,
    "members": MEMBERS,
    "slackChannel": {"channelId": "C01EXAMPLE", "channelName": "product-launch"},
}

CONTEXTS = [  # NativeContexts.swift:WorkspaceContext
    {"scopeId": PERSONAL, "kind": "personal", "name": None, "isPrivate": True,
     "sessionCount": 2, "project": None},
    {"scopeId": PROJECT_SCOPE, "kind": "project", "name": "Launch plan", "isPrivate": False,
     "sessionCount": 1, "project": PROJECT},
    {"scopeId": CHANNEL_SCOPE, "kind": "channel", "name": "product-launch", "isPrivate": False,
     "sessionCount": 1, "project": None},
    {"scopeId": GROUP_SCOPE, "kind": "group", "name": "Offsite planning", "isPrivate": True,
     "sessionCount": 1, "project": None,
     "groupMembers": [
         {"principalId": USER, "displayName": "Alex Kim", "avatarUrl": None},
         {"principalId": "jordan.lee", "displayName": "Jordan Lee", "avatarUrl": None},
     ]},
]

MODELS = ["claude-sonnet", "claude-opus", "gpt-large"]
RUNTIME_SELECTION = {"modelId": "claude-sonnet", "effortLevel": "auto", "fastMode": False}


def runtime_config(scope):  # RuntimeControls.swift:RuntimeConfiguration
    return {
        "scopeId": scope,
        "models": MODELS,
        "modelCatalog": {
            "claude-sonnet": {"id": "claude-sonnet", "label": "Claude Sonnet",
                              "provider": "anthropic", "reasoning": True,
                              "effortLevels": ["auto", "low", "medium", "high"]},
            "claude-opus": {"id": "claude-opus", "label": "Claude Opus",
                            "provider": "anthropic", "reasoning": True,
                            "effortLevels": ["auto", "low", "medium", "high", "xhigh"]},
            "gpt-large": {"id": "gpt-large", "label": "GPT Large", "provider": "openai",
                          "reasoning": True, "effortLevels": ["auto", "low", "high"]},
        },
        "orgDefault": RUNTIME_SELECTION,
        "scopeOverride": None,
        "effective": RUNTIME_SELECTION,
        "unavailableReason": None,
        "fastModeModelIds": ["claude-opus"],
    }


MODEL_STATUS = {  # NativeSettings.swift:ModelAccountStatus
    "account": "company",
    "individualModelAuth": True,
    "required": False,
    "connections": [{"provider": "anthropic", "kind": "oauth"}],
}

INBOX_LOOPS = [  # NativeInbox.swift:NativeInboxLoop
    {"id": "loop-email", "name": "Email triage", "source": "gmail", "sources": ["gmail"],
     "selected": True, "count": 3,
     "syncCron": {"id": "cron-email-sync", "enabled": True, "lastFiredAt": ago(20 * MIN)},
     "ingestionActive": True, "prioritize": True},
    {"id": "loop-slack", "name": "Slack mentions", "source": "slack", "sources": ["slack"],
     "selected": True, "count": 1, "syncCron": None, "ingestionActive": True,
     "prioritize": False},
]
INBOX_AVAILABLE = [
    {"id": "loop-support", "name": "Support follow-ups", "source": "generic",
     "sources": ["generic"], "selected": False, "count": 0, "syncCron": None,
     "ingestionActive": False, "prioritize": False},
]


def inbox_item(id, loop, source, title, sender, snippet, minutes, priority="normal",
               state="open"):
    # NativeInbox.swift:NativeInboxItem
    payload = {"title": title, "from": sender, "fromDetail": None, "snippet": snippet,
               "source": source, "externalUrl": None, "context": None, "sentChat": False,
               "images": None, "gmail": None}
    if source == "gmail":
        payload["gmail"] = {"to": ["alex.kim@example.com"], "cc": [], "subject": title}
        payload["fromDetail"] = sender.lower().replace(" ", ".") + "@example.com"
    return {
        "id": id, "loopId": loop, "state": state, "summary": snippet, "parkedReason": None,
        "source": source, "sourcePayload": payload, "sourceAt": ago(minutes * MIN),
        "proposal": None,
        "thread": [
            {"id": f"{id}-m1", "role": "user", "text": snippet, "at": ago(minutes * MIN)},
        ],
        "actionKind": None, "actionResult": None, "updatedAt": ago(minutes * MIN),
        "triage": {"priority": priority, "groupId": None},
    }


INBOX_ITEMS = [
    inbox_item("in-1", "loop-email", "gmail", "Contract renewal for next year", "Morgan Diaz",
               "Can we schedule a call this week to go over the renewal terms?", 15, "high"),
    inbox_item("in-2", "loop-email", "gmail", "Invoice 1042 is ready", "Billing Team",
               "Your invoice for November is attached.", 120, "normal"),
    inbox_item("in-3", "loop-slack", "slack", "Question about the launch date", "Jordan Lee",
               "Are we still on track for the 14th?", 45, "urgent"),
    inbox_item("in-4", "loop-email", "gmail", "Welcome to the design meetup", "Events Team",
               "Thanks for signing up. Here are the details for Thursday.", 600, "low"),
]

SENT_MAIL = [  # NativeSentMail.swift:NativeSentEmail
    {"id": "sent-1", "threadId": "t-1", "to": "morgan.diaz@example.com",
     "subject": "Re: Contract renewal for next year", "snippet": "Thursday at 2pm works.",
     "sentAt": ago(3 * HOUR), "from": "alex.kim@example.com", "cc": None,
     "body": "Thursday at 2pm works for me. I will send an invite.", "html": False,
     "attachments": None, "rfcMessageId": "<sent-1@example.com>", "conversation": None},
    {"id": "sent-2", "threadId": "t-2", "to": "jordan.lee@example.com",
     "subject": "Offsite agenda", "snippet": "Here is the draft agenda for the offsite.",
     "sentAt": ago(DAY), "from": "alex.kim@example.com", "cc": "sam.patel@example.com",
     "body": "Here is the draft agenda for the offsite. Let me know what to change.",
     "html": False, "attachments": ["agenda.pdf"], "rfcMessageId": "<sent-2@example.com>",
     "conversation": None},
]

LOOPS = [  # NativeLoops.swift:NativeLoop
    {"id": "loop-email", "name": "Email triage", "icon": "envelope",
     "purpose": "Sort incoming email and draft replies.",
     "playbook": "Read new email, label priority, and draft a reply when one is needed.",
     "playbookVersion": 3, "successCondition": "Every email is labeled within an hour.",
     "shipActions": [{"action": "send_email", "gate": "review"}],
     "state": "enabled", "health": "healthy", "healthReason": None, "owner": USER,
     "cronId": "cron-email-sync", "lastFiredAt": ago(20 * MIN),
     "triage": {"prioritize": {"enabled": True, "instructions": None},
                "consolidate": {"enabled": False, "instructions": None}}},
    {"id": "loop-slack", "name": "Slack mentions", "icon": "bubble.left",
     "purpose": "Collect mentions that need an answer.",
     "playbook": "Gather mentions and suggest a short reply.", "playbookVersion": 1,
     "successCondition": "No mention waits more than a day.",
     "shipActions": [{"action": "post_message", "gate": "review"}],
     "state": "enabled", "health": "healthy", "healthReason": None, "owner": USER,
     "cronId": None, "lastFiredAt": ago(2 * HOUR), "triage": None},
    {"id": "loop-support", "name": "Support follow-ups", "icon": "lifepreserver",
     "purpose": None, "playbook": "Check open tickets and remind owners.",
     "playbookVersion": 1, "successCondition": "Tickets get a reply within two days.",
     "shipActions": [], "state": "paused", "health": "degraded",
     "healthReason": "No new tickets for a week.", "owner": USER, "cronId": None,
     "lastFiredAt": None, "triage": None},
]


def loop_detail(loop):  # NativeLoops.swift:NativeLoopDetail
    return {
        "loop": loop,
        "items": [  # NativeLoops.swift:NativeLoopItem
            {"id": "in-1", "sourceKey": "gmail:msg-1", "sourceSummary": "Contract renewal",
             "source": "gmail", "status": "awaiting_review", "attempts": 1,
             "parkedReason": None},
            {"id": "in-2", "sourceKey": "gmail:msg-2", "sourceSummary": "Invoice 1042",
             "source": "gmail", "status": "done", "attempts": 0, "parkedReason": None},
        ],
        "outputs": [  # NativeLoops.swift:NativeLoopOutput
            {"id": "out-1", "title": "Reply to Morgan Diaz",
             "summary": "Proposes a call on Thursday at 2pm.", "shipAction": "send_email",
             "externalRef": None, "state": "ready", "decisionNote": None, "decidedBy": None},
        ],
        "vitals": {"queue": {"queued": 2, "inProgress": 1}, "openOutputs": 1},
        "triageAvailable": True,
    }


INGESTION = {  # NativeLoops.swift:NativeIngestion
    "sources": [
        {"id": "src-1", "kind": "gmail", "enabled": True, "url": "https://example.com/hooks/1",
         "channels": None, "gmail": {"email": "alex.kim@example.com",
                                     "expiresAt": NOW + 6 * DAY},
         "lastReceivedAt": ago(20 * MIN), "lastError": None},
    ],
    "gmailAvailable": True,
}


def cron(id, title, message, schedule, next_in, last_ago, **extra):  # NativeCrons.swift:NativeCron
    row = {"id": id, "ownerScopeId": PERSONAL, "owner": USER, "title": title, "action": None,
           "loopId": None, "message": message, "schedule": schedule, "destination": None,
           "enabled": True, "archived": False, "lastFiredAt": ago(last_ago),
           "nextFireAt": NOW + next_in, "createdAt": ago(30 * DAY), "scopeName": "Personal",
           "permission": "manage"}
    row.update(extra)
    return row


CRONS = [
    cron("cron-standup", "Morning briefing", "Summarize my calendar and inbox for today.",
         {"everyMs": None, "firstFireAt": None, "cron": "0 8 * * 1-5",
          "timezone": "America/New_York"}, 14 * HOUR, 10 * HOUR),
    cron("cron-weekly", "Weekly report", "Draft my weekly status report.",
         {"everyMs": None, "firstFireAt": None, "cron": "0 16 * * 5",
          "timezone": "America/New_York"}, 3 * DAY, 4 * DAY),
    cron("cron-email-sync", "Email sync", None,
         {"everyMs": 30 * MIN, "firstFireAt": None, "cron": None, "timezone": None},
         10 * MIN, 20 * MIN, action="sync_inbox", loopId="loop-email"),
]
SHARED_CRONS = [
    cron("cron-team", "Team digest", "Post a digest of yesterday's launch channel.",
         {"everyMs": None, "firstFireAt": None, "cron": "0 9 * * *", "timezone": "UTC"},
         20 * HOUR, 4 * HOUR, ownerScopeId=CHANNEL_SCOPE, owner="jordan.lee",
         scopeName="product-launch", permission="view"),
]
CRON_RUNS = [  # NativeCrons.swift:NativeCronRun
    {"fireKey": "fk-1", "firedAt": ago(DAY), "status": "ok", "note": None,
     "reply": "You have four meetings today and two emails that need a reply.",
     "sessionId": "s-quarterly"},
    {"fireKey": "fk-2", "firedAt": ago(2 * DAY), "status": "ok", "note": None,
     "reply": "Light day: one meeting and no urgent email.", "sessionId": None},
]

WEBHOOKS = [  # NativeWebhooks.swift:NativeWebhook
    {"id": "wh-1", "action": "Summarize new support tickets and post them to me.",
     "verification": {"scheme": "hmac-sha256", "secret": None},
     "filters": [{"path": "event.type", "in": ["ticket.created"]}], "enabled": True,
     "createdAt": ago(10 * DAY), "lastFiredAt": ago(3 * HOUR), "lastError": None,
     "url": "https://example.com/hooks/wh-1"},
    {"id": "wh-2", "action": "Log deploy notifications.",
     "verification": {"scheme": "none", "secret": None}, "filters": None, "enabled": False,
     "createdAt": ago(40 * DAY), "lastFiredAt": None, "lastError": None,
     "url": "https://example.com/hooks/wh-2"},
]
WEBHOOK_EVENTS = [  # NativeWebhooks.swift:NativeWebhookEvent
    {"receivedAt": ago(3 * HOUR), "payload": '{"event":{"type":"ticket.created","id":"T-88"}}',
     "sessionId": None},
    {"receivedAt": ago(DAY), "payload": '{"event":{"type":"ticket.created","id":"T-87"}}',
     "sessionId": None},
]

SKILLS = [  # NativeSkills.swift:NativeSkill ("id" maps to resourceID)
    {"id": "sk-1", "name": "meeting-notes", "description": "Turn a transcript into notes.",
     "body": "Summarize decisions, owners, and dates as a bulleted list.",
     "scope": "personal", "shadowed": False, "editable": True, "scopeId": PERSONAL,
     "status": "active", "version": 2, "source": "user", "pack": None, "assetCount": 0,
     "requiredCapabilities": None, "files": None},
    {"id": "sk-2", "name": "release-notes", "description": "Draft release notes from a list "
     "of changes.", "body": "Group changes by area and write one line each.",
     "scope": "group", "shadowed": False, "editable": True, "scopeId": GROUP_SCOPE,
     "status": "active", "version": 1, "source": "user", "pack": None, "assetCount": 1,
     "requiredCapabilities": None, "files": [{"path": "template.md", "executable": False}]},
    {"id": "sk-3", "name": "spreadsheet-cleanup", "description": "Tidy up a CSV file.",
     "body": None, "scope": "org", "shadowed": False, "editable": False, "scopeId": None,
     "status": "active", "version": 4, "source": "pack",
     "pack": {"packId": "data-tools", "commit": "a1b2c3d", "upstreamName": "csv-tidy"},
     "assetCount": 2, "requiredCapabilities": ["files"], "files": None},
]

APPS = [  # NativeApps.swift:NativeApp
    {"id": "app-1", "status": "running", "ownerScopeId": PERSONAL, "createdBy": USER,
     "createdInScope": PERSONAL, "currentVersion": 3, "appliedVersion": 3,
     "webUrl": "https://example.com/apps/expense-tracker", "name": "expense-tracker",
     "displayName": "Expense tracker", "permission": "write", "embedAncestors": None,
     "versions": [{"version": 3, "createdAt": ago(DAY), "commit": "c3"},
                  {"version": 2, "createdAt": ago(5 * DAY), "commit": "c2"}]},
    {"id": "app-2", "status": "running", "ownerScopeId": PROJECT_SCOPE, "createdBy": "jordan.lee",
     "createdInScope": PROJECT_SCOPE, "currentVersion": 1, "appliedVersion": 1,
     "webUrl": "https://example.com/apps/launch-board", "name": "launch-board",
     "displayName": "Launch board", "permission": "read", "embedAncestors": None,
     "versions": [{"version": 1, "createdAt": ago(8 * DAY), "commit": None}]},
    {"id": "app-3", "status": "archived", "ownerScopeId": PERSONAL, "createdBy": USER,
     "createdInScope": PERSONAL, "currentVersion": 1, "appliedVersion": 1, "webUrl": None,
     "name": "old-poll", "displayName": "Lunch poll", "permission": "write",
     "embedAncestors": None, "versions": None},
]

KEYCHAIN = {  # NativeKeychain.swift:NativeKeychainOverview
    "connectorCredentials": [
        {"credentialId": "cc-1", "host": "api.github.com", "accountType": "user",
         "expiresAt": None},
    ],
    "credentials": [  # NativeKeychain.swift:NativeCredential
        {"id": "cred-1", "service": "Analytics API", "kind": "api_key",
         "envKey": "ANALYTICS_API_KEY", "accountLabel": "alex.kim@example.com",
         "host": "analytics.example.com", "fingerprint": "sk-...4f2a", "expiresAt": None},
        {"id": "cred-2", "service": "Staging database", "kind": "password",
         "envKey": "STAGING_DB_PASSWORD", "accountLabel": "readonly",
         "host": "db.example.com", "fingerprint": None, "expiresAt": NOW + 30 * DAY},
    ],
    "grants": [  # NativeKeychain.swift:NativeCredentialGrant
        {"id": "grant-1", "credentialId": "cred-1", "audienceScopeId": PROJECT_SCOPE,
         "mode": "standing", "purpose": "Weekly usage report", "status": "active",
         "expiresAt": NOW + 7 * DAY},
    ],
    "asks": [  # NativeKeychain.swift:NativeCredentialAsk
        {"id": "ask-1", "credentialId": "cred-2", "requesterId": "jordan.lee",
         "requesterScopeId": GROUP_SCOPE, "requestedMode": "once",
         "purpose": "Check last night's import", "expiresAt": NOW + DAY},
    ],
    "scopeNames": {PROJECT_SCOPE: "Launch plan", GROUP_SCOPE: "Offsite planning",
                   PERSONAL: "Personal"},
}

CONNECTORS = {  # NativeKeychain.swift:NativeConnectors
    "providers": {
        "google": {"connected": True, "needsReconnect": False, "available": True,
                   "refreshError": None},
        "github": {"connected": True, "needsReconnect": False, "available": True,
                   "refreshError": None},
        "notion": {"connected": False, "needsReconnect": False, "available": True,
                   "refreshError": None},
        "slack": {"connected": False, "needsReconnect": False, "available": True,
                  "refreshError": None},
    }
}

TOOLKITS = {  # NativeConnectedApps.swift:NativeToolkitPage
    "items": [
        {"id": "gmail", "name": "Gmail", "description": "Read and send email."},
        {"id": "googlecalendar", "name": "Google Calendar",
         "description": "See and schedule events."},
        {"id": "github", "name": "GitHub", "description": "Work with issues and pull requests."},
        {"id": "notion", "name": "Notion", "description": "Search and edit pages."},
        {"id": "linear", "name": "Linear", "description": "Track issues and projects."},
    ],
    "nextCursor": None,
}
CONNECTIONS = {  # NativeConnectedApps.swift:NativeConnectionPage
    "items": [
        {"id": "acct-1", "toolkit": "gmail", "userId": USER, "missingScopes": []},
        {"id": "acct-2", "toolkit": "github", "userId": USER, "missingScopes": ["repo"]},
    ],
    "nextCursor": None,
}

MEMORY = [  # NativeMemory.swift:MemoryFact
    {"id": "mem-1", "text": "Prefers meeting notes as short bullet lists.",
     "createdAt": ago(2 * DAY)},
    {"id": "mem-2", "text": "Works in the America/New_York time zone.",
     "createdAt": ago(10 * DAY)},
    {"id": "mem-3", "text": "Manages the product launch for the spring release.",
     "createdAt": ago(20 * DAY)},
]

FILES_OWNED = [  # NativeFiles.swift:WorkspaceFile
    {"id": "file-1", "name": "Q1 planning.pdf", "mimetype": "application/pdf",
     "sizeBytes": 248_133, "direction": "in", "createdAt": ago(DAY),
     "createdInScope": PERSONAL, "ownerScopeId": PERSONAL, "openable": True},
    {"id": "file-2", "name": "Offsite budget.csv", "mimetype": "text/csv", "sizeBytes": 4_210,
     "direction": "out", "createdAt": ago(3 * DAY), "createdInScope": GROUP_SCOPE,
     "ownerScopeId": PERSONAL, "openable": True},
    {"id": "file-3", "name": "Whiteboard photo.jpg", "mimetype": "image/jpeg",
     "sizeBytes": 1_204_551, "direction": "in", "createdAt": ago(6 * DAY),
     "createdInScope": PERSONAL, "ownerScopeId": PERSONAL, "openable": True},
]
FILES_SHARED = [
    {"id": "file-4", "name": "Launch checklist.md", "mimetype": "text/markdown",
     "sizeBytes": 3_002, "direction": "out", "createdAt": ago(2 * DAY),
     "createdInScope": PROJECT_SCOPE, "ownerScopeId": PROJECT_SCOPE, "openable": True},
]

AMBIENT_POLICY = {  # NativeContexts.swift:AmbientPolicy
    "orders": "Answer questions about the launch timeline. Stay quiet otherwise.",
    "bots": {"deploy-bot": {"mode": "rollup", "rollupHours": 24},
             "calendar-bot": {"mode": "ignore", "rollupHours": None}},
    "ambientEnabled": True,
    "updatedAt": ago(DAY),
}

PEOPLE = [  # NativeContexts.swift:DirectoryPerson
    {"principalId": "jordan.lee", "displayName": "Jordan Lee", "type": "user",
     "avatarUrl": None},
    {"principalId": "sam.patel", "displayName": "Sam Patel", "type": "user", "avatarUrl": None},
    {"principalId": "morgan.diaz", "displayName": "Morgan Diaz", "type": "user",
     "avatarUrl": None},
]


# --- Route handlers -------------------------------------------------------------------------

def q1(query, name, default=None):
    return query.get(name, [default])[0]


def get_sessions(query, _m):  # Models.swift:ConversationList
    status = q1(query, "status")
    scope = q1(query, "scope")
    if status == "archived":
        rows = ARCHIVED
    else:
        rows = [s for s in SESSIONS if status != "waiting" or s.get("awaitingInput")]
    if scope:
        rows = [s for s in all_sessions() if s["scopeId"] == scope]
    if q1(query, "surface") == "web":
        rows = [s for s in rows if s["surface"] == "web"]
    if q1(query, "before"):
        rows = []
    pinned = [s for s in rows if s.get("pinned")]
    rest = [s for s in rows if not s.get("pinned")]
    return 200, {"pinned": pinned, "sessions": rest, "nextCursor": None}


def get_session_row(query, _m):  # Models.swift:ConversationUpdate
    row = find_session(id=q1(query, "id"))
    return (200, {"session": row}) if row else None


def get_transcript(query, m):  # Models.swift:Transcript
    sid = unquote(m.group(1))
    row = find_session(id=sid)
    if not row:
        return None
    items = ITEMS.get(sid, [])
    if q1(query, "beforeSeq"):
        items = []
    prompts = [i["createdAt"] for i in items if i["kind"] == "UserMessage"]
    return 200, {
        "items": items,
        "earlierItems": 0,
        "latestPromptAt": prompts[-1] if prompts else None,
        "pins": [],
        "session": row,
        "goal": None,
    }


def get_transcript_item(_q, m):  # TranscriptDecoding.swift:TranscriptItemResponse
    sid, seq = unquote(m.group(1)), int(m.group(2))
    for item in ITEMS.get(sid, []):
        if item["seq"] == seq:
            return 200, {"item": item}
    return None


def post_session(body, m):  # Models.swift:ConversationUpdate
    row = find_session(id=unquote(m.group(1)))
    if not row:
        return None
    for key in ("title", "pinned", "archived", "color", "unread"):
        if key in body:
            row[key] = body[key]
    if "archived" in body:
        with LOCK:
            src, dst = (SESSIONS, ARCHIVED) if body["archived"] else (ARCHIVED, SESSIONS)
            if row in src:
                src.remove(row)
                dst.insert(0, row)
    return 200, {"session": row}


def post_turn(body, _m):  # Models.swift:Submission
    thread = body.get("threadRef", "")
    row = find_session(thread=thread)
    if not row:
        sid = thread.rsplit(":", 1)[-1] or str(uuid.uuid4())
        row = {"id": sid, "scopeId": body.get("scopeId", PERSONAL), "threadRef": thread,
               "surface": "web", "canContinue": True, "title": body.get("text", "")[:40],
               "lastActivityAt": int(time.time() * 1000), "working": False,
               "awaitingInput": False, "pinned": False, "archived": False, "unread": False}
        with LOCK:
            SESSIONS.insert(0, row)
    run_id = f"run-{uuid.uuid4().hex[:8]}"
    reply = "Got it. Here is a short answer for your test conversation."
    now = int(time.time() * 1000)
    with LOCK:
        items = ITEMS.setdefault(row["id"], [])
        seq = (items[-1]["seq"] if items else 0) + 1
        items.append({"kind": "UserMessage", "sessionId": row["id"], "seq": seq,
                      "createdAt": now, "turnId": run_id, "text": body.get("text", ""),
                      "body": {"name": "Alex Kim", "speakerId": USER}})
        items.append({"kind": "AgentMessage", "sessionId": row["id"], "seq": seq + 1,
                      "createdAt": now + 1, "turnId": run_id, "text": reply, "body": {}})
        row["lastActivityAt"] = now
    return 200, {"runId": run_id, "status": "ok", "reply": reply, "reason": None,
                 "pendingApprovals": None}


def get_inbox(query, _m):  # NativeInbox.swift:NativeInboxFeed
    loop = q1(query, "loopId")
    view = q1(query, "view", "open")
    items = [i for i in INBOX_ITEMS if not loop or i["loopId"] == loop]
    if view != "open":
        items = []
    return 200, {"selected": INBOX_LOOPS, "available": INBOX_AVAILABLE, "items": items,
                 "total": len(INBOX_ITEMS), "nextCursor": None, "filter": "human"}


def get_inbox_item(_q, m):  # NativeInbox.swift:NativeInboxDetail
    item_id = unquote(m.group(2))
    for item in INBOX_ITEMS:
        if item["id"] == item_id:
            return 200, {"item": item, "outputs": loop_detail(LOOPS[0])["outputs"]}
    return None


def get_loop(_q, m):
    loop_id = unquote(m.group(1))
    for loop in LOOPS:
        if loop["id"] == loop_id:
            return 200, loop_detail(loop)
    return None


def get_sent(_q, m):  # NativeSentMail.swift:NativeSentEmail
    for mail in SENT_MAIL:
        if mail["id"] == unquote(m.group(1)):
            return 200, mail
    return None


def get_skill(_q, m):  # NativeSkills.swift:NativeSkillResult
    for skill in SKILLS:
        if skill["id"] == unquote(m.group(1)):
            return 200, {"skill": skill}
    return None


def get_app(_q, m):  # NativeApps.swift:NativeAppResult
    for app in APPS:
        if app["id"] == unquote(m.group(1)):
            return 200, {"app": app}
    return None


def get_search(query, _m):  # SearchView.swift:ConversationSearchResults
    term = (q1(query, "q") or "").strip().lower()
    hits = []
    for row in all_sessions():
        for item in ITEMS.get(row["id"], []):
            text = item["text"] or ""
            if not term or term in text.lower() or term in row["title"].lower():
                hits.append({"sessionId": row["id"], "title": row["title"],
                             "snippet": text[:120], "seq": item["seq"], "entryType": "message",
                             "archived": row.get("archived", False)})
                break
    if not hits:  # keep something on screen for any query
        row = SESSIONS[0]
        hits.append({"sessionId": row["id"], "title": row["title"],
                     "snippet": ITEMS[row["id"]][1]["text"][:120], "seq": 2,
                     "entryType": "message", "archived": False})
    return 200, {"hits": hits[:5]}


def get_resource_search(query, _m):  # SearchView.swift:ResourceSearchResults
    term = (q1(query, "q") or "").strip().lower()
    pool = (
        [{"id": s["id"], "kind": "skills", "title": s["name"], "snippet": s["description"]}
         for s in SKILLS]
        + [{"id": c["id"], "kind": "crons", "title": c["title"], "snippet": c["message"] or ""}
           for c in CRONS]
        + [{"id": a["id"], "kind": "apps", "title": a["displayName"], "snippet": a["name"]}
           for a in APPS if a["status"] != "archived"]
        + [{"id": "launch-plan", "kind": "contexts", "title": "Launch plan",
            "snippet": "Project with 3 members"}]
    )
    hits = [h for h in pool if not term or term in (h["title"] + h["snippet"]).lower()]
    return 200, {"hits": (hits or pool)[:5], "failed": [], "limited": []}


def get_directory(query, _m):  # NativeContexts.swift:DirectoryMatches
    term = (q1(query, "q") or "").lower()
    matches = [p for p in PEOPLE
               if not term or term in p["displayName"].lower() or term == p["principalId"]]
    return 200, {"matches": matches}


GET_ROUTES = [
    (r"/me", lambda q, m: (200, IDENTITY)),
    (r"/api/sessions", get_sessions),
    (r"/api/sessions/row", get_session_row),
    # What AMATE returns for a conversation the user can no longer read (approvals still answer).
    (r"/api/sessions/s-gone(?:/(?:children|side-chats|background|swarm|items/\d+))?",
     lambda q, m: (404, {"error": "not_found"})),
    # NativeAgentTrailModel.swift: children decode as ConversationList
    (r"/api/sessions/([^/]+)/children",
     lambda q, m: (200, {"sessions": [], "nextCursor": None})),
    (r"/api/sessions/([^/]+)/approvals", lambda q, m: (200, {"approvals": []})),  # ApprovalList
    (r"/api/sessions/([^/]+)/side-chats",
     lambda q, m: (200, {"sessions": []})),  # NativeConversationTools.swift:NativeSideChat list
    (r"/api/sessions/([^/]+)/background",
     lambda q, m: (200, {"jobs": [], "watches": [], "crons": []})),  # NativeBackground
    (r"/api/sessions/([^/]+)/swarm",  # NativeSwarm.swift:SwarmView ("self" -> member)
     lambda q, m: (200, {"id": "sw-root", "self": {"id": "sw-root", "parentId": None,
                                                   "sessionId": unquote(m.group(1)),
                                                   "depth": 0, "state": "idle",
                                                   "control": None},
                         "peers": []})),
    (r"/api/sessions/([^/]+)/items/(\d+)", get_transcript_item),
    (r"/api/sessions/([^/]+)", get_transcript),
    # QueuedRuns.swift:QueuedInputsResponse. No active run, so the app never opens the SSE.
    (r"/api/runs/active", lambda q, m: (200, {"runId": None, "queued": []})),
    (r"/api/runs/([^/]+)",  # Models.swift:Run
     lambda q, m: (200, {"status": "done", "partial": None,
                         "result": {"status": "ok", "reply": None, "reason": None,
                                    "pendingApprovals": None}})),
    (r"/api/contexts", lambda q, m: (200, {"contexts": CONTEXTS})),
    (r"/api/contexts/([^/]+)/ambient-policy",
     lambda q, m: (200, {"policy": AMBIENT_POLICY})),  # AmbientPolicyResponse
    (r"/api/channel-header-pin",  # NativeContexts.swift:ChannelHeaderPin
     lambda q, m: (200, {"configured": None, "default": True})),
    (r"/api/projects", lambda q, m: (200, {"projects": [PROJECT]})),  # not read by the app
    (r"/api/projects/([^/]+)", lambda q, m: (200, {"project": PROJECT})),  # not read by the app
    (r"/api/runtime-config",
     lambda q, m: (200, runtime_config(q1(q, "scopeId", PERSONAL)))),
    (r"/api/user-model-auth/status", lambda q, m: (200, MODEL_STATUS)),
    (r"/api/composio/slack",  # NativeSettings.swift:NativeSlackAccountView.Status
     lambda q, m: (200, {"connected": True, "user": "Alex Kim",
                         "workspace": "Example Workspace"})),
    (r"/api/composio/toolkits", lambda q, m: (200, TOOLKITS)),
    (r"/api/composio/connections", lambda q, m: (200, CONNECTIONS)),
    (r"/api/connectors", lambda q, m: (200, CONNECTORS)),
    (r"/api/keychain/overview", lambda q, m: (200, KEYCHAIN)),
    (r"/api/inbox", get_inbox),
    (r"/api/inbox/sent",  # NativeSentMail.swift:NativeSentMailPage
     lambda q, m: (200, {"accountType": "default", "messages": SENT_MAIL,
                         "nextPageToken": None, "accountEmail": "alex.kim@example.com"})),
    (r"/api/inbox/sent/([^/]+)", get_sent),
    (r"/api/loops", lambda q, m: (200, {"loops": LOOPS})),  # NativeLoopList
    (r"/api/loops/([^/]+)/ingestion", lambda q, m: (200, INGESTION)),
    (r"/api/loops/([^/]+)/items/([^/]+)", get_inbox_item),
    (r"/api/loops/([^/]+)", get_loop),
    (r"/api/crons", lambda q, m: (200, {"crons": CRONS, "visible": SHARED_CRONS})),
    (r"/api/crons/([^/]+)/runs", lambda q, m: (200, {"runs": CRON_RUNS})),  # NativeCronRuns
    (r"/api/webhooks", lambda q, m: (200, {"webhooks": WEBHOOKS})),  # NativeWebhookList
    (r"/api/webhooks/([^/]+)/events",
     lambda q, m: (200, {"events": WEBHOOK_EVENTS})),  # NativeWebhookEvents
    (r"/api/skills", lambda q, m: (200, {"skills": SKILLS})),  # NativeSkillList
    (r"/api/skills/([^/]+)", get_skill),
    (r"/api/apps", lambda q, m: (200, {"apps": APPS})),  # NativeAppList
    (r"/api/apps/([^/]+)/share",  # NativeApps.swift:NativeAppGrants ("public" -> isPublic)
     lambda q, m: (200, {"public": False, "externalSharing": False,
                         "grantees": [{"scope": PROJECT_SCOPE, "permission": "read"}]})),
    (r"/api/apps/([^/]+)", get_app),
    (r"/api/memory", lambda q, m: (200, {"facts": MEMORY})),  # MemoryFacts
    (r"/api/files",  # NativeFiles.swift:WorkspaceFilePage
     lambda q, m: (200, {"owned": FILES_OWNED, "shared": FILES_SHARED, "nextCursor": None})),
    (r"/api/search", get_search),
    (r"/api/resources/search", get_resource_search),
    (r"/api/directory/resolve", get_directory),
    (r"/api/voice", lambda q, m: (200, {"enabled": False})),  # NativeVoice.swift:Capability
    (r"/api/ui-state", lambda q, m: (200, {})),  # only PUT is used by the app
]

GET_ROUTES = [(re.compile(p + r"/?$"), h) for p, h in GET_ROUTES]


def mutation(method, path, body):
    """Minimal success replies. Most callers decode MutationReceipt (NativeCrons.swift), which
    accepts any object; the routes below answer the ones that decode a real type."""
    m = re.match(r"/api/sessions/([^/]+)$", path)
    if m and method in ("POST", "PATCH"):
        return post_session(body, m)
    if path == "/api/turn":
        return post_turn(body, None)
    m = re.match(r"/api/sessions/([^/]+)/fork$", path)
    if m:  # NativeConversationTools.swift: Result { session: Conversation }
        row = find_session(id=unquote(m.group(1))) or SESSIONS[0]
        fork = dict(row, id=f"{row['id']}-fork", threadRef=f"web:{USER}:{row['id']}-fork",
                    title=f"{row['title']} (copy)", surface="web", canContinue=True,
                    forkedFrom={"sessionId": row["id"], "title": row["title"]})
        return 200, {"session": fork}
    if path == "/api/suggested-activities":  # Models.swift:SuggestedActivitiesResponse
        return 200, {"activities": IDENTITY["suggestedActivities"], "pending": False}
    if path == "/api/suggested-activities/dismiss":
        return 200, {"dismissed": True}
    if path == "/api/ui-state":  # NativeInbox.swift: Receipt { ok }
        return 200, {"ok": True}
    if path == "/api/channel-header-pin":
        return 200, {"configured": body.get("on"), "default": True}
    if re.match(r"/api/contexts/[^/]+/ambient-policy$", path):
        return 200, {"policy": dict(AMBIENT_POLICY, updatedAt=int(time.time() * 1000))}
    if path == "/api/runtime-config":
        sel = {"modelId": body.get("modelId", "claude-sonnet"),
               "effortLevel": body.get("effortLevel"), "fastMode": body.get("fastMode")}
        cfg = runtime_config(body.get("scopeId", PERSONAL))
        cfg["scopeOverride"] = sel
        cfg["effective"] = sel
        return 200, cfg
    if path.startswith("/api/user-model-auth/account"):
        return 200, MODEL_STATUS
    if path == "/api/memory":
        return 200, {"facts": MEMORY}
    if path == "/api/projects" or re.match(r"/api/projects/", path):
        return 200, {"project": PROJECT}
    m = re.match(r"/api/apps/([^/]+)/share$", path)
    if m:
        return 200, {"public": bool(body.get("public", False)), "externalSharing": False,
                     "grantees": [{"scope": PROJECT_SCOPE, "permission": "read"}]}
    if path == "/api/webhooks" and method == "POST":  # NativeWebhookCreated
        return 200, {"webhook": WEBHOOKS[0], "url": WEBHOOKS[0]["url"]}
    m = re.match(r"/api/loops/([^/]+)/items/([^/]+)/(action|followup)$", path)
    if m:
        return get_inbox_item(None, m)
    m = re.match(r"/api/loops/([^/]+)$", path)
    if m:  # NativeLoopReceipt
        loop = next((l for l in LOOPS if l["id"] == unquote(m.group(1))), None)
        return 200, {"loop": loop}
    if path == "/api/inbox/sent-chat":
        return 200, {"item": INBOX_ITEMS[0], "outputs": []}
    return 200, {"ok": True}


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version = "FakeServer/1.0"

    def log_message(self, *args):
        pass

    def reply(self, status, payload):
        data = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def read_body(self):
        length = int(self.headers.get("Content-Length") or 0)
        raw = self.rfile.read(length) if length else b""
        if not raw or "json" not in (self.headers.get("Content-Type") or ""):
            return {}
        try:
            value = json.loads(raw)
        except ValueError:
            return {}
        return value if isinstance(value, dict) else {}

    def handle_method(self, method):
        parts = urlsplit(self.path)
        path, query = parts.path, parse_qs(parts.query, keep_blank_values=True)
        shown = path + (f"?{parts.query}" if parts.query else "")
        result = None
        if method == "GET":
            for pattern, handler in GET_ROUTES:
                match = pattern.match(path)
                if match:
                    result = handler(query, match)
                    break
        else:
            body = self.read_body()
            result = mutation(method, path, body)
        if result is None:
            log(f"404 {method} {shown}")
            self.reply(404, {"error": "not found"})
            return
        status, payload = result
        log(f"{status} {method} {shown}")
        self.reply(status, payload)

    def do_GET(self):
        self.handle_method("GET")

    def do_POST(self):
        self.handle_method("POST")

    def do_PUT(self):
        self.handle_method("PUT")

    def do_PATCH(self):
        self.handle_method("PATCH")

    def do_DELETE(self):
        self.handle_method("DELETE")


def main():
    global LOG_FILE
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--log")
    args = parser.parse_args()
    LOG_FILE = args.log
    server = ThreadingHTTPServer(("127.0.0.1", args.port), Handler)
    print(f"listening on http://127.0.0.1:{args.port}", file=sys.stderr, flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
