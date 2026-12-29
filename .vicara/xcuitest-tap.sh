#!/usr/bin/env bash
# amate-apple の UI 試験 testRemovedConversation（PRM-83）を xcodebuild で走らせ、結果を tap の形に訳す。
# xctest-tap.sh と同じく木の根で走らせ、SIM_ID と xcodegen が要る。DerivedData の置き場も同じ（LEDGER_DERIVED_DATA）。
# 試験は偽の workspace（木の scripts/fake-qm-server.py）を http://localhost:8765 で読む。8765 は試験に書き込まれているので、
# 的を並べて走らせない（-j 1）。server は回ごとに起こし直し、終わりに止める（会話の状態を前の回から持ち越さない）。
# 試験の名と結果は、xcodebuild の画面の字でなく結果の束（.xcresult）から scripts/xcresult-tap.py が読む。画面の字にはアプリの出力も混ざり、
# 行が割れると試験が黙って 1 本減る（2026-12-30 の走行 52576873377 で 83 本が 82 本に 2 回減った。原因は行の割れと見ている）。読めない回・build が落ちた回は
# 理由を stderr に書き、tap を何も出さず 1 で終わる。ratchet は土台ならそこで止まり、的なら died（判定できず）と読む（赤とは数えない）。
# どの assert で落ちたかは tap に混ぜず、LEDGER_UI_ERRORS があればその file に、回ごとの見出しと xcodebuild の「<file>.swift:<行>: error: 」の行を足す。
set -uo pipefail
: "${SIM_ID:?SIM_ID が要る}"
port=8765
# 前の回の server が残っていると、この回の木の server が bind できず、古い木の答えで試験が走る
if curl -sf --max-time 2 "http://localhost:$port/me" > /dev/null 2>&1; then
  echo "port $port に既に何かが答えている。止める" >&2
  exit 1
fi
scripts/prepare-qm.sh >&2 && xcodegen generate >&2 || exit 1
out=$(mktemp -d "${TMPDIR:-/tmp}/xcresult.XXXXXX") || exit 1
log=${LEDGER_FAKE_LOG:-$PWD/../fake-qm-server.log}
python3 scripts/fake-qm-server.py --port "$port" --log "$log" > /dev/null 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null; wait "$server" 2>/dev/null; rm -rf "$out"' EXIT
up=
for _ in $(seq 1 20); do
  kill -0 "$server" 2>/dev/null || break
  curl -sf --max-time 2 "http://localhost:$port/me" > /dev/null && { up=1; break; }
  sleep 0.5
done
[ -n "$up" ] || { echo "偽の workspace が起きなかった" >&2; exit 1; }
# 署名は amate-apple の CI と同じ。UI 試験は session を keychain に保存するので、無署名だと simulator が拒む
xcodebuild test -project Amate.xcodeproj -scheme Amate -onlyUsePackageVersionsFromResolvedFile \
  -destination "id=$SIM_ID" -derivedDataPath "${LEDGER_DERIVED_DATA:-$PWD/../amate-apple-dd}" -resultBundlePath "$out/run.xcresult" \
  -only-testing:AmateUITests/AmateScreensUITests/testRemovedConversation \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= 2>&1 |
  awk -v hdr="$(date -u +%Y-%m-%dT%H:%M:%SZ) $PWD" '
BEGIN { ef = ENVIRON["LEDGER_UI_ERRORS"]; if (ef != "") print "## " hdr >> ef }
# 例: /Users/runner/…/AmateScreensUITests.swift:120: error: -[AmateUITests.AmateScreensUITests testRemovedConversation] : XCTAssertFalse failed …
ef != "" && /^\/.*\.swift:[0-9]+: error: / { print >> ef }
{ print > "/dev/stderr" }'
status=${PIPESTATUS[0]}
python3 scripts/xcresult-tap.py "$out/run.xcresult" "$status" || exit 1
exit "$status"
