#!/usr/bin/env bash
# How a note becomes a sound: ginger in headphones, then a sine, a square built from sines and the triangle bass
# that clicked, with the inside of an ear lighting up. 40 seconds, the theme twice. Writes kitty-tiktok-waves.mp4
# and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The headphones and notes are drawn only for this video.
draw_sprites() {
  python3 "$here/stages/waves.py" "$1"
}

make_video waves "$@"
