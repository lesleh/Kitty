#!/usr/bin/env bash
# The cat versus the cursor: swats, pats, a pounce, zoomies and a nap.
# Writes kitty-tiktok.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
make_video cursor "$@"
