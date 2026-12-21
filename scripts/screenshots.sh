#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .github/assets
STILL_SCREENSHOTS="$PWD/.github/assets" swift test --filter ScreenshotTests
for scene in reel drive outage chase alien; do
  sips -Z 1440 ".github/assets/$scene.jpg" >/dev/null
done
