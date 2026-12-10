#!/usr/bin/env bash
# amate-apple の UI 試験 testRemovedConversation（PRM-83）を xcodebuild で走らせ、結果の行を tap の形に訳す。
# xctest-tap.sh と同じく木の根で走らせ、SIM_ID と xcodegen が要る。DerivedData の置き場も同じ（LEDGER_DERIVED_DATA）。
# 試験は偽の workspace（木の scripts/fake-qm-server.py）を http://localhost:8765 で読む。8765 は試験に書き込まれているので、
# 的を並べて走らせない（-j 1）。server は回ごとに起こし直し、終わりに止める（会話の状態を前の回から持ち越さない）。
# 走り切った回だけ「# tests N」「# fail M」を出す。build が落ちた回・server が起きない回は何も出さず、ratchet は died と読む。
# どの assert で落ちたかは tap に混ぜず、LEDGER_UI_ERRORS があればその file に、回ごとの見出しと xcodebuild の「<file>.swift:<行>: error: 」の行を足す。
set -uo pipefail
: "${SIM_ID:?SIM_ID が要る}"
port=8765
# 前の回の server が残っていると、この回の木の server が bind できず、古い木の答えで試験が走る
if curl -sf --max-time 2 "http://localhost:$port/me" > /dev/null 2>&1; then
  echo "port $port に既に何かが答えている。止める" >&2
  exit 0
fi
scripts/prepare-qm.sh >&2 && xcodegen generate >&2 || exit 0
log=${LEDGER_FAKE_LOG:-$PWD/../fake-qm-server.log}
python3 scripts/fake-qm-server.py --port "$port" --log "$log" > /dev/null 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null; wait "$server" 2>/dev/null' EXIT
up=
for _ in $(seq 1 20); do
  kill -0 "$server" 2>/dev/null || break
  curl -sf --max-time 2 "http://localhost:$port/me" > /dev/null && { up=1; break; }
  sleep 0.5
done
[ -n "$up" ] || { echo "偽の workspace が起きなかった" >&2; exit 0; }
# 署名は amate-apple の CI と同じ。UI 試験は session を keychain に保存するので、無署名だと simulator が拒む
xcodebuild test -project Amate.xcodeproj -scheme Amate -onlyUsePackageVersionsFromResolvedFile \
  -destination "id=$SIM_ID" -derivedDataPath "${LEDGER_DERIVED_DATA:-$PWD/../amate-apple-dd}" \
  -only-testing:AmateUITests/AmateScreensUITests/testRemovedConversation \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= 2>&1 |
  awk -v hdr="$(date -u +%Y-%m-%dT%H:%M:%SZ) $PWD" '
BEGIN { ef = ENVIRON["LEDGER_UI_ERRORS"]; if (ef != "") print "## " hdr >> ef }
# 例: /Users/runner/…/AmateScreensUITests.swift:120: error: -[AmateUITests.AmateScreensUITests testRemovedConversation] : XCTAssertFalse failed …
ef != "" && /^\/.*\.swift:[0-9]+: error: / { print >> ef }
# 例: Test Case '"'"'-[AmateUITests.AmateScreensUITests testRemovedConversation]'"'"' passed (41.207 seconds).
/^Test Case .*-\[[A-Za-z0-9_]+\.[A-Za-z0-9_]+ [A-Za-z0-9_]+\]. (passed|failed)/ {
  s = $0; sub(/^Test Case .*-\[/, "", s); split(s, a, /[]. ]/)
  name = a[1] "/" a[2] "/" a[3]
  if ($0 ~ /\]. passed/) { n++; print "ok " n " - " name } else { n++; f++; print "not ok " n " - " name }
  next
}
/^Test Suite .(All tests|Selected tests|AmateUITests\.xctest). (passed|failed)/ { last = 1; next }
last && /Executed [0-9]+ tests?, with/ { done = 1 }
{ last = 0 }
END { if (done) { print "# tests " n + 0; print "# fail " f + 0 } }'
