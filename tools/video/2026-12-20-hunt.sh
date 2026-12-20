#!/usr/bin/env bash
# The cursor video's premise, remade: ginger has never caught the cursor, until it turns into the spinning beach ball
# on the drop and he freezes the Mac. Writes kitty-tiktok-hunt.mp4 and kitty-tiktok-hunt-no-music.mp4 to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The flat ears from the tuneup video, for the taunt.
draw_sprites() {
  mkdir -p "$1"
  python3 "$here/stages/tuneup.py" "$1"
}

make_video hunt "$@"
