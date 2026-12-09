#!/bin/bash
# Builds upstream/qm-desk for Apple silicon and puts the binary at Generated/desk/desk.
# Cargo's output goes to Generated/desk/target, so the upstream copy stays unmodified.
# whisper-rs builds whisper.cpp, which needs CMake.
set -euo pipefail
cd "$(dirname "$0")/.."
target=aarch64-apple-darwin
export CARGO_TARGET_DIR="$PWD/Generated/desk/target"
cargo build --release --locked --manifest-path upstream/qm-desk/Cargo.toml --target "$target"
cp "$CARGO_TARGET_DIR/$target/release/desk" Generated/desk/desk
lipo -archs Generated/desk/desk
