#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export STILL_FFMPEG="$(command -v ffmpeg)"
test -x "$STILL_FFMPEG" || { echo "Install FFmpeg with libx264 first." >&2; exit 1; }
export STILL_VIDEO_DIR="$(mktemp -d)"
trap 'rm -rf "$STILL_VIDEO_DIR"' EXIT
swift test --filter WebsiteVideoTests
mkdir -p apps/docs/public/videos
cp "$STILL_VIDEO_DIR"/grain.png "$STILL_VIDEO_DIR"/*.mp4 apps/docs/public/videos/
