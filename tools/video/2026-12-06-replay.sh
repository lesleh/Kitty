#!/usr/bin/env bash
# A sports-style instant replay of the swat: the old cat misses by a mile, then the new swat in slow
# motion, from two angles, until the paw meets the cursor on the drop.
# Writes kitty-tiktok-replay.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The old swat, which only this video draws.
draw_sprites() {
  python3 "$here/stages/replay.py" "$1"
}

make_video replay "$@"
