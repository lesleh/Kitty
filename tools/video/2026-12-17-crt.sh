#!/usr/bin/env bash
# Why pixel art looks too sharp now: ginger's face goes from the squares an LCD draws to the glowing lines a TV's beam
# paints and its red, green and blue stripes, then a curved TV picture switches on with him filling it and the camera
# pushes through the glass into him. Writes kitty-tiktok-crt.mp4 and kitty-tiktok-crt-no-music.mp4 to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

make_video crt "$@"
