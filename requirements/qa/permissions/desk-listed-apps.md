# Objects × operations × permissions: ほかの app の画面（AMATE Desk の一覧に載せた app・同じ Mac）

## A-027 ほかの app の画面（AMATE Desk の一覧に載せた app・同じ Mac） × 読む
- Page: https://docs.amate.ai/apple/requirements/#op-A-027
- Type: 取得. Operation: 読む. Original name: ui__mac_desk_read. Via: 直接
- Permissions: サインイン前の人 該当しない / サインインした利用者 該当しない / 仕組み 条件つき
- Note: 道具は入力欄の頼みに clientTools として載せる。一歩の前と後を D-005 に書き、AMATE Desk（X-07）に頼み、答えを run の signal で返す。list はこの Mac で答え、AMATE Desk に頼まない
- Promises: PRM-110 (RD-110), PRM-111 (RD-111), PRM-112 (RD-112), PRM-113 (RD-113), PRM-114 (RD-114), PRM-115 (RD-115), PRM-116 (RD-116), PRM-117 (RD-117), PRM-118 (RD-118), PRM-119 (RD-119)
- Requirement detail RD-110: The Mac app offers the AMATE Desk reading tool (ui__mac_desk_read, 60-second timeout) with a request only when AMATE Desk is ready, not paused, has its settings saved and lists at least one app, and only when this Mac's journal of steps is open and not full. The tool's app argument takes only the listed apps' bundle IDs.
- Requirement detail RD-111: The tool's description names this Mac by its computer name in double quotes (a double quote in the name becomes a single quote), lists each app as "Name (bundle ID)", tells the AI to use step list to learn which apps are running, and stays within 2,000 characters.
- Requirement detail RD-112: A call's arguments must match the tool's schema: step is required and is one of list, look, scroll and choose; no other keys; a reading step names an app and list names none. Any other call is answered as refused without reaching AMATE Desk or the journal. The step's deadline is set by the Mac app, 45 seconds after the call is seen, not taken from the arguments.
- Requirement detail RD-113: A call is answered only in a run whose request this Mac sent with the tool, for five minutes from sending, once per call ID, and only for the name ui__mac_desk_read. Other runs' calls are refused, a request merged into another run takes no step, and calls to the server's own tools are left alone.
- Requirement detail RD-114: Once a step in a run ends stopped, timed out or failed, or a message is inserted into the run, every later call in that run is refused without reaching AMATE Desk.
- Requirement detail RD-115: The Mac app reads a call from the run's event stream, whether its arguments come with the start event, inside a retried call, or as argument deltas up to the end event, and sends the answer to the run's signal as a client_result carrying only the call ID and the result.
- Requirement detail RD-116: Each step is written to the journal before AMATE Desk runs it and again before its answer is sent. Without a journal, or when the before line cannot be written, the call is refused and nothing runs. When the after line cannot be written, the result is withheld, the step is answered as failed and the run ends.
- Requirement detail RD-117: Each journal line carries the hash of the line before it, the Mac's name and an ID for this launch. A journal whose last line is unfinished, unreadable or out of chain is not opened. At launch, a step with a before line but no after line gets an unknown line. Once the journal holds 1,000 lines, no further step is written or run.
- Requirement detail RD-118: For the element a step touches, the journal keeps only its role and its first quoted name, never its value, description, placeholder or URL. When the element's ID appears on two lines, or not at all, nothing is kept.
- Requirement detail RD-119: Step list is answered on this Mac without asking AMATE Desk to take a step: it names only the listed apps that are running now, and is written to the journal with no app. While AMATE Desk is paused, list is refused without reading the running apps, and the run goes on.
- Entry 1: 内部のきっかけ `AI の回の中で ui__mac_desk_read が呼ばれる`
  - 条件: サインインした人が入力欄から頼んだ回で、AMATE Desk が ready・止めていない・一覧に app が在り、記録が開けて満ちていないとき
  - 根拠: `AmateMac/QuickAsk.swift:357`
