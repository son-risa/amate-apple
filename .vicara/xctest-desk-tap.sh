#!/usr/bin/env bash
# Runs the AMATE Desk unit tests (AmateDeskTests, scheme AmateDesk) with xcodebuild and turns the result lines into tap
# (the ratchet runner's output: tap). Run it from the root of the amate-apple tree, on an Apple Silicon Mac.
# Modeled on xctest-mac-tap.sh. Like ci.yml's desk job, it first builds the Rust binary (scripts/build-desk.sh), which the
# app bundles. DerivedData goes to LEDGER_DERIVED_DATA when set, else next to the tree; when it is shared, do not run
# targets side by side (-j 1).
# Only a run that finished (an "Executed N tests" line right after the end of the whole bundle) prints "# tests N" and
# "# fail M". A run whose build failed prints nothing, and ratchet reads it as died.
# Not run yet (2026-12-25): this Mac has 8GB and does not run xcodebuild. Run it once on the M5 (through slot.ts) before
# binding mutation targets to the Desk promises.
set -uo pipefail
# Re-apply the patches to the upstream copy, rebuild the Desk binary and regenerate the project every time, so a target
# that breaks project.yml or the Rust side reaches the build (see xctest-mac-tap.sh).
scripts/prepare-qm.sh >&2 && scripts/build-desk.sh >&2 && xcodegen generate >&2 || exit 0
xcodebuild test -project Amate.xcodeproj -scheme AmateDesk -onlyUsePackageVersionsFromResolvedFile \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath "${LEDGER_DERIVED_DATA:-$PWD/../amate-apple-desk-dd}" -only-testing:AmateDeskTests \
  -testLanguage en -testRegion US \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= 2>&1 | awk '
# e.g. Test Case '"'"'-[AmateDeskTests.ReadPlanTests testOnlyContainersAreScrolled]'"'"' passed (0.002 seconds).
/^Test Case .*-\[[A-Za-z0-9_]+\.[A-Za-z0-9_]+ [A-Za-z0-9_]+\]. (passed|failed)/ {
  s = $0; sub(/^Test Case .*-\[/, "", s); split(s, a, /[]. ]/)
  name = a[1] "/" a[2] "/" a[3]
  if ($0 ~ /\]. passed/) { n++; print "ok " n " - " name } else { n++; f++; print "not ok " n " - " name }
  next
}
# XCTest also prints "Executed" per class, so count only the line right after the end of the whole bundle
/^Test Suite .(All tests|Selected tests|AmateDeskTests\.xctest). (passed|failed)/ { last = 1; next }
last && /Executed [0-9]+ tests?, with/ { done = 1 }
{ last = 0 }
END { if (done) { print "# tests " n + 0; print "# fail " f + 0 } }'
