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
git subtree split --prefix=ios -b ios-split main

cd "$root"
git subtree pull --prefix=upstream/qm-ios --squash "$work/qm" ios-split \
  -m "Update upstream/qm-ios to yc-software/qm $upstream"
