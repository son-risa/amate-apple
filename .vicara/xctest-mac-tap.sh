#!/usr/bin/env bash
# amate-apple の Mac の単体試験（AmateMacTests、scheme AmateMac）を xcodebuild で走らせ、結果を tap の形（ratchet の走らせ役 output: tap）に訳す。
# amate-apple の木の根で走らせる。Apple Silicon の Mac で走らせる（xctest-tap.sh と違い SIM_ID は要らない）。DerivedData は LEDGER_DERIVED_DATA があればそこ、無ければ木の隣
# （run-mutation の写しでは写しと一緒に消える）。LEDGER_DERIVED_DATA を共有するなら、的を並べて走らせない（-j 1）。
# 試験の名と結果は、xcodebuild の画面の字でなく結果の束（.xcresult）から scripts/xcresult-tap.py が読む。画面の字にはアプリの出力も混ざり、
# 行が割れると試験が黙って 1 本減る（2026-12-30 の走行 52576873377 で 83 本が 82 本に 2 回減った。原因は行の割れと見ている）。読めない回・build が落ちた回は
# 理由を stderr に書き、tap を何も出さず 1 で終わる。ratchet は土台ならそこで止まり、的なら died（判定できず）と読む（赤とは数えない）。
set -uo pipefail
# 試験は英語の文と比べるので、-testLanguage en -testRegion US で走らせる。Mac の模擬機は無く、試験はその Mac の言語で動く。日本語の Mac では指定なしだと
# 13 本が訳の文で落ちた（2026-12-15、M5 の vicara で初めて走らせたとき）。CI の機械は英語なので指定なしでも通っていた
# 毎回、prepare-qm.sh で上流の写しにパッチを当て直し（失敗をここで直に見る）、xcodegen で project を作り直す。run-mutation の写しは
# 元の木の Amate.xcodeproj・Amate/Info.plist も写すので、作り直さないと project.yml を壊す的（Info.plist の中身・INFOPLIST_KEY_*）が build に届かない
scripts/prepare-qm.sh >&2 && xcodegen generate >&2 || exit 1
out=$(mktemp -d "${TMPDIR:-/tmp}/xcresult.XXXXXX") || exit 1
trap 'rm -rf "$out"' EXIT
xcodebuild test -project Amate.xcodeproj -scheme AmateMac -onlyUsePackageVersionsFromResolvedFile \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath "${LEDGER_DERIVED_DATA:-$PWD/../amate-apple-mac-dd}" -resultBundlePath "$out/run.xcresult" -only-testing:AmateMacTests \
  -testLanguage en -testRegion US \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= \
  AMATE_KEYCHAIN_CONDITION=AMATE_FILE_KEYCHAIN >&2 2>&1
status=$?
python3 scripts/xcresult-tap.py "$out/run.xcresult" "$status" || exit 1
exit "$status"
