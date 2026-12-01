#!/bin/bash
# Writes the qm sources the app builds: upstream/qm-ios/QM with patches/qm-ios/*.patch applied, in Generated/qm.
# The upstream copy itself stays unmodified; a patch that no longer applies stops the build.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf Generated/qm
mkdir -p Generated/qm
cp -R upstream/qm-ios/QM Generated/qm/QM
for p in patches/qm-ios/*.patch; do
  patch -d Generated/qm -p1 -N -F 0 -V none -s -i "$PWD/$p"
done
if find Generated/qm \( -name '*.rej' -o -name '*.orig' \) | grep -q .; then
  echo "A patch left .rej or .orig files in Generated/qm." >&2
  exit 1
fi
