#!/usr/bin/env bash
# A breakdown of how the blowup video's cat explodes: the burst replayed with one more effect each time, and debug
# overlays showing how each works. 40 seconds, the theme twice. Writes kitty-tiktok-vfx.mp4 and a -no-music copy
# to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The blowup video's sprites, for its heart eyes.
draw_sprites() {
  python3 "$here/stages/blowup.py" "$1"
}

make_video vfx "$@"
