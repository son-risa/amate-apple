#!/usr/bin/env bash
# amate-apple の Mac の単体試験（AmateMacTests、scheme AmateMac）を xcodebuild で走らせ、結果の行を tap の形（ratchet の走らせ役 output: tap）に訳す。
# amate-apple の木の根で走らせる。Apple Silicon の Mac で走らせる（xctest-tap.sh と違い SIM_ID は要らない）。DerivedData は LEDGER_DERIVED_DATA があればそこ、無ければ木の隣
# （run-mutation の写しでは写しと一緒に消える）。LEDGER_DERIVED_DATA を共有するなら、的を並べて走らせない（-j 1）。
# 走り切った回（試験の束全体の終わりの行の直後に「Executed N tests」が出た回）だけ「# tests N」「# fail M」を出す。build が落ちた回は何も出さず、ratchet は died と読む。
set -uo pipefail
# 試験は英語の文と比べるので、-testLanguage en -testRegion US で走らせる。Mac の模擬機は無く、試験はその Mac の言語で動く。日本語の Mac では指定なしだと
# 13 本が訳の文で落ちた（2026-12-15、M5 の vicara で初めて走らせたとき）。CI の機械は英語なので指定なしでも通っていた
# 毎回、prepare-qm.sh で上流の写しにパッチを当て直し（失敗をここで直に見る）、xcodegen で project を作り直す。run-mutation の写しは
# 元の木の Amate.xcodeproj・Amate/Info.plist も写すので、作り直さないと project.yml を壊す的（Info.plist の中身・INFOPLIST_KEY_*）が build に届かない
scripts/prepare-qm.sh >&2 && xcodegen generate >&2 || exit 0
xcodebuild test -project Amate.xcodeproj -scheme AmateMac -onlyUsePackageVersionsFromResolvedFile \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath "${LEDGER_DERIVED_DATA:-$PWD/../amate-apple-mac-dd}" -only-testing:AmateMacTests \
  -testLanguage en -testRegion US \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= \
  AMATE_KEYCHAIN_CONDITION=AMATE_FILE_KEYCHAIN 2>&1 | awk '
# 例: Test Case '"'"'-[AmateMacTests.QuickAskTests testANewRequestStartsAConversationOfItsOwn]'"'"' passed (0.002 seconds).
/^Test Case .*-\[[A-Za-z0-9_]+\.[A-Za-z0-9_]+ [A-Za-z0-9_]+\]. (passed|failed)/ {
  s = $0; sub(/^Test Case .*-\[/, "", s); split(s, a, /[]. ]/)
  name = a[1] "/" a[2] "/" a[3]
  if ($0 ~ /\]. passed/) { n++; print "ok " n " - " name } else { n++; f++; print "not ok " n " - " name }
  next
}
# XCTest は class ごとにも「Executed」を出すので、束全体の終わり（Selected tests・All tests・AmateTests.xctest）の直後だけを数える
/^Test Suite .(All tests|Selected tests|AmateMacTests\.xctest). (passed|failed)/ { last = 1; next }
last && /Executed [0-9]+ tests?, with/ { done = 1 }
{ last = 0 }
END { if (done) { print "# tests " n + 0; print "# fail " f + 0 } }'
