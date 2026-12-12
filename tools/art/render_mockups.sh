#!/usr/bin/env bash
# Renders tools/art/mockups/*.html to docs/art/mockups/*.png at 1920x1080.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p docs/art/mockups
for f in tools/art/mockups/*.html; do
  n=$(basename "$f" .html)
  node tools/art/render.js "$f" "docs/art/mockups/$n.png" 1920 1080 1
  echo "docs/art/mockups/$n.png"
done
