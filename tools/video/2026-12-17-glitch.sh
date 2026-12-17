#!/usr/bin/env bash
# Ginger swats a black cat that crosses the Dock twice, and the screen turns into falling green code until he taps a
# glowing symbol. Writes kitty-tiktok-glitch.mp4 and kitty-tiktok-glitch-no-music.mp4 to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

make_video glitch "$@"
