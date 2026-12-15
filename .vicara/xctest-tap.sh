#!/usr/bin/env bash
# amate-apple の単体試験（AmateTests）を xcodebuild で走らせ、結果の行を tap の形（ratchet の走らせ役 output: tap）に訳す。
# amate-apple の木の根で走らせる。SIM_ID（シミュレータの udid）が要る。DerivedData は LEDGER_DERIVED_DATA があればそこ、無ければ木の隣
# （run-mutation の写しでは写しと一緒に消える）。LEDGER_DERIVED_DATA を共有するなら、的を並べて走らせない（-j 1）。
# 試験は英語の文と比べるので、-testLanguage en -testRegion US で走らせる。日本語の模擬機では指定なしだと、壊していない元でも
# TST-104（AppConnectionTests の英語のエラー文）が落ちる（2026-12-15、vicara の iPhone 17 の模擬機で見た）。
# 走り切った回（試験の束全体の終わりの行の直後に「Executed N tests」が出た回）だけ「# tests N」「# fail M」を出す。build が落ちた回は何も出さず、ratchet は died と読む。
set -uo pipefail
: "${SIM_ID:?SIM_ID が要る}"
# 毎回、prepare-qm.sh で上流の写しにパッチを当て直し（失敗をここで直に見る）、xcodegen で project を作り直す。run-mutation の写しは
# 元の木の Amate.xcodeproj・Amate/Info.plist も写すので、作り直さないと project.yml を壊す的（Info.plist の中身・INFOPLIST_KEY_*）が build に届かない
scripts/prepare-qm.sh >&2 && xcodegen generate >&2 || exit 0
xcodebuild test -project Amate.xcodeproj -scheme Amate -onlyUsePackageVersionsFromResolvedFile \
  -destination "id=$SIM_ID" -derivedDataPath "${LEDGER_DERIVED_DATA:-$PWD/../amate-apple-dd}" -only-testing:AmateTests \
  -testLanguage en -testRegion US \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= 2>&1 | awk '
# 例: Test Case '"'"'-[AmateTests.ErrorMessageTests testNotFoundCodeIsNotShown]'"'"' passed (0.002 seconds).
/^Test Case .*-\[[A-Za-z0-9_]+\.[A-Za-z0-9_]+ [A-Za-z0-9_]+\]. (passed|failed)/ {
  s = $0; sub(/^Test Case .*-\[/, "", s); split(s, a, /[]. ]/)
  name = a[1] "/" a[2] "/" a[3]
  if ($0 ~ /\]. passed/) { n++; print "ok " n " - " name } else { n++; f++; print "not ok " n " - " name }
  next
}
# XCTest は class ごとにも「Executed」を出すので、束全体の終わり（Selected tests・All tests・AmateTests.xctest）の直後だけを数える
/^Test Suite .(All tests|Selected tests|AmateTests\.xctest). (passed|failed)/ { last = 1; next }
last && /Executed [0-9]+ tests?, with/ { done = 1 }
{ last = 0 }
END { if (done) { print "# tests " n + 0; print "# fail " f + 0 } }'
