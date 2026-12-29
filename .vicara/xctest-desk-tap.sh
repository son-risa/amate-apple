#!/usr/bin/env bash
# Runs the AMATE Desk unit tests (AmateDeskTests, scheme AmateDesk) with xcodebuild and turns the results into tap
# (the ratchet runner's output: tap). Run it from the root of the amate-apple tree, on an Apple Silicon Mac.
# Modeled on xctest-mac-tap.sh. Like ci.yml's desk job, it first builds the Rust binary (scripts/build-desk.sh), which the
# app bundles. DerivedData goes to LEDGER_DERIVED_DATA when set, else next to the tree; when it is shared, do not run
# targets side by side (-j 1).
# The names and results come from the result bundle (.xcresult), read by scripts/xcresult-tap.py, not from xcodebuild's output: the app
# writes to that stream too, and a line it cuts into loses a test without a word (the likely cause of the 82 of 83 tests listed twice in run 52576873377 of 2026-12-30).
# When the bundle cannot be read or the build failed, it says why on stderr, prints no tap and exits 1: ratchet stops if that was the
# baseline, and reads a target as died, not judged (never as red).
# Run it on the M5 (through slot.ts), not on a Mac with 8GB. It needs cargo on the PATH.
set -uo pipefail
# Re-apply the patches to the upstream copy, rebuild the Desk binary and regenerate the project every time, so a target
# that breaks project.yml or the Rust side reaches the build (see xctest-mac-tap.sh).
scripts/prepare-qm.sh >&2 && scripts/build-desk.sh >&2 && xcodegen generate >&2 || exit 1
out=$(mktemp -d "${TMPDIR:-/tmp}/xcresult.XXXXXX") || exit 1
trap 'rm -rf "$out"' EXIT
xcodebuild test -project Amate.xcodeproj -scheme AmateDesk -onlyUsePackageVersionsFromResolvedFile \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath "${LEDGER_DERIVED_DATA:-$PWD/../amate-apple-desk-dd}" -resultBundlePath "$out/run.xcresult" -only-testing:AmateDeskTests \
  -testLanguage en -testRegion US \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= >&2 2>&1
status=$?
python3 scripts/xcresult-tap.py "$out/run.xcresult" "$status" || exit 1
exit "$status"
