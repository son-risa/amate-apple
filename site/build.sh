#!/usr/bin/env bash
# Builds the English site into site/public/ and the Japanese site into site/public/ja/.
set -euo pipefail
cd "$(dirname "$0")"

rm -rf public
# English first: its build cleans site_dir, which would remove public/ja/.
zensical build --strict -f mkdocs.en.yml
zensical build --strict -f mkdocs.ja.yml
