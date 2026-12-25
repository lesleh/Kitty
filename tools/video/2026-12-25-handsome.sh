#!/usr/bin/env bash
# Benjie answers an advert for someone tall, dark and handsome. It is cut to a TikTok sound that is added in TikTok's
# editor at post time, so it writes kitty-tiktok-handsome.mp4 to build/video with only its sound effects, which play
# under that sound.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

music=false

# His sunglasses and head tilt, and Catman from the catman video.
draw_sprites() {
  mkdir -p "$1"
  python3 "$here/stages/handsome.py" "$1"
  python3 "$here/stages/catman.py" "$1"
}

make_video handsome "$@"
