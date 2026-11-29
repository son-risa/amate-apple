#!/usr/bin/env bash
# Update upstream/qm-ios from yc-software/qm's ios/ directory.
# git subtree works on whole repositories, so split ios/ out of a clone first.
set -euo pipefail

root=$(git rev-parse --show-toplevel)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

git clone -q --single-branch --no-tags --no-checkout https://github.com/yc-software/qm "$work/qm"
cd "$work/qm"
git sparse-checkout set ios
git checkout -q main
upstream=$(git rev-parse --short main)
want=$(git rev-parse main:ios)
# --ignore-joins: do not trust git-subtree-* trailers that upstream commit messages may carry.
git subtree split --ignore-joins --prefix=ios -b ios-split main
test "$(git rev-parse 'ios-split^{tree}')" = "$want" || { echo "split tree differs from main:ios" >&2; exit 1; }

cd "$root"
git subtree pull --prefix=upstream/qm-ios --squash "$work/qm" ios-split \
  -m "Update upstream/qm-ios to yc-software/qm $upstream"
# Local edits under upstream/qm-ios survive a merge; the copy must stay unmodified.
test "$(git rev-parse HEAD:upstream/qm-ios)" = "$want" || {
  echo "upstream/qm-ios differs from yc-software/qm $upstream:ios" >&2
  exit 1
}
