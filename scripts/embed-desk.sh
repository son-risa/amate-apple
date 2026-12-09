#!/bin/bash
# Run by Xcode after AmateDesk is built (project.yml), before the app is signed.
# Puts desk (scripts/build-desk.sh) beside the app's executable, signed with the app's identity and the
# hardened runtime, and writes the launchd agent's property list with the Mach service named after the team.
set -euo pipefail
contents="$TARGET_BUILD_DIR/$CONTENTS_FOLDER_PATH"
src="$SRCROOT/Generated/desk/desk"
if [ ! -x "$src" ]; then
  echo "error: $src is missing; run scripts/build-desk.sh first." >&2
  exit 1
fi
mkdir -p "$contents/MacOS"
cp "$src" "$contents/MacOS/desk"
if [ "${CODE_SIGNING_ALLOWED:-YES}" = YES ]; then
  identity="${EXPANDED_CODE_SIGN_IDENTITY:--}"
  flags=(--force --options runtime --sign "$identity")
  # Notarization needs a secure timestamp; an ad-hoc signature cannot have one.
  if [ "$identity" != "-" ] && [[ " ${OTHER_CODE_SIGN_FLAGS:-} " != *" --timestamp "* ]]; then
    flags+=(--timestamp)
  fi
  if [ -n "${OTHER_CODE_SIGN_FLAGS:-}" ]; then
    # shellcheck disable=SC2206
    flags+=($OTHER_CODE_SIGN_FLAGS)
  fi
  codesign "${flags[@]}" "$contents/MacOS/desk"
fi

group="jp.co.sonrisa.amate"
if [ -n "${DEVELOPMENT_TEAM:-}" ]; then
  group="$DEVELOPMENT_TEAM.$group"
fi
mkdir -p "$contents/Library/LaunchAgents"
plist="$contents/Library/LaunchAgents/$PRODUCT_BUNDLE_IDENTIFIER.plist"
rm -f "$plist"
/usr/libexec/PlistBuddy \
  -c "Add :Label string $PRODUCT_BUNDLE_IDENTIFIER" \
  -c "Add :BundleProgram string Contents/MacOS/$EXECUTABLE_NAME" \
  -c "Add :ProgramArguments array" \
  -c "Add :ProgramArguments:0 string $EXECUTABLE_NAME" \
  -c "Add :ProgramArguments:1 string --agent" \
  -c "Add :MachServices dict" \
  -c "Add :MachServices:$group.desk bool true" \
  -c "Add :RunAtLoad bool true" \
  -c "Add :LimitLoadToSessionType string Aqua" \
  -c "Add :AssociatedBundleIdentifiers array" \
  -c "Add :AssociatedBundleIdentifiers:0 string $PRODUCT_BUNDLE_IDENTIFIER" \
  "$plist"
