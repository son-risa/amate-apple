#!/bin/bash
# Puts the committed Package.resolved where Xcode reads it in the generated project,
# so every package (Firebase's own dependencies included) builds at the versions pinned there.
set -euo pipefail
cd "$(dirname "$0")/.."
dir=Amate.xcodeproj/project.xcworkspace/xcshareddata/swiftpm
mkdir -p "$dir"
cp Package.resolved "$dir/Package.resolved"
