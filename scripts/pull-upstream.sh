#!/usr/bin/env bash
# Replace upstream/qm-ios with the ios/ tree of yc-software/qm's main and commit it.
# Only the tree's objects are copied, so nothing in upstream commit messages is read.
set -euo pipefail

root=$(git rev-parse --show-toplevel)
cd "$root"
if ! git diff --quiet --ignore-submodules=none || ! git diff --cached --quiet --ignore-submodules=none; then
  echo "Commit or stash your changes first." >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git clone -q --depth 1 --branch main --single-branch --no-tags --no-checkout https://github.com/yc-software/qm "$work/qm"
upstream=$(git -C "$work/qm" rev-parse HEAD)
want=$(git -C "$work/qm" rev-parse 'HEAD:ios')
git -C "$work/qm" rev-list --objects "$want" | git -C "$work/qm" pack-objects -q --stdout | git unpack-objects -q

before=$(git rev-parse HEAD)
git rm -rq --cached upstream/qm-ios
rm -rf upstream/qm-ios
git read-tree --prefix=upstream/qm-ios/ -u "$want"
test "$(git write-tree --prefix=upstream/qm-ios/)" = "$want"
if [ "$(git rev-parse HEAD:upstream/qm-ios)" = "$want" ]; then
  echo "upstream/qm-ios is already at yc-software/qm ${upstream:0:9}."
  exit 0
fi
git -c core.hooksPath=/dev/null commit -q --no-verify -m "Update upstream/qm-ios to yc-software/qm ${upstream:0:9}" \
  -m "Upstream: https://github.com/yc-software/qm/tree/$upstream/ios"
test "$(git rev-parse HEAD:upstream/qm-ios)" = "$want"
# Hooks are off for the commit; still check that nothing outside the copy changed.
test "$(git rev-parse HEAD^)" = "$before"
outside=$(git diff --name-only --ignore-submodules=none "$before" HEAD -- . ':(exclude)upstream/qm-ios')
test -z "$outside"
echo "Updated upstream/qm-ios to yc-software/qm ${upstream:0:9}."
if ! git diff --quiet "$before" HEAD -- upstream/qm-ios/QM/QMApp.swift; then
  echo "QMApp.swift changed: carry the change into Amate/QMRoot.swift (see README, Updating upstream)." >&2
fi
