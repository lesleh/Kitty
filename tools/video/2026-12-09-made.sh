#!/usr/bin/env bash
# How the cat videos are made: a timeline, a scene, layers, frames and sound, with a door gag around it. 40 seconds,
# the theme twice. Writes kitty-tiktok-made.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The door is drawn only for this video.
draw_sprites() {
  python3 "$here/stages/door.py" "$1"
}

make_video made "$@"
