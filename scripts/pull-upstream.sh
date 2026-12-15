#!/usr/bin/env bash
# Replace upstream/qm-ios with the ios/ tree of yc-software/qm's main and commit it.
# Only the tree's objects are copied, so nothing in upstream commit messages is read.
# Usage: scripts/pull-upstream.sh [full commit id]
# With a commit id, take that commit instead of main, e.g. the one the server was last merged with.
set -euo pipefail

ref=refs/heads/main
if [ $# -gt 1 ]; then
  echo "Usage: $0 [full commit id]" >&2
  exit 2
fi
if [ $# -eq 1 ]; then
  # [[ =~ ]] matches the whole string, so an id followed by a newline is refused too.
  if ! [[ $1 =~ ^[0-9a-f]{40}$ ]]; then
    echo "Give the full 40-character commit id." >&2
    exit 2
  fi
  ref=$1
fi

root=$(git rev-parse --show-toplevel)
cd "$root"
if ! git diff --quiet --ignore-submodules=none || ! git diff --cached --quiet --ignore-submodules=none; then
  echo "Commit or stash your changes first." >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git init -q "$work/qm"
git -C "$work/qm" fetch -q --depth 1 --no-tags https://github.com/yc-software/qm "$ref"
upstream=$(git -C "$work/qm" rev-parse FETCH_HEAD)
test "$(git -C "$work/qm" cat-file -t FETCH_HEAD)" = commit
if [ $# -eq 1 ]; then test "$upstream" = "$ref"; fi
want=$(git -C "$work/qm" rev-parse 'FETCH_HEAD:ios')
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
# A patch that no longer applies, or a new string with "QM", shows up here rather than in CI.
scripts/prepare-qm.sh
scripts/check-strings.py
