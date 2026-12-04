#!/usr/bin/env bash
# The cat spots a mouse, chases it up and down the Dock to music that keeps speeding up, and misses it on the drop.
# Writes kitty-tiktok-mouse.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
make_video mouse "$@"
