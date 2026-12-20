#!/usr/bin/env bash
# Benjie jams to the new theme, then a rewind shows this morning, when the old theme blared and he hated it. The
# theme mixer rebuilds it a part at a time. Writes kitty-tiktok-tuneup.mp4 and kitty-tiktok-tuneup-no-music.mp4 to
# build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# Its own score is the point of the video, so the music keeps its level over the effects.
music_gain=0.5

# The flat ears, and the headphones and notes from the waves video.
draw_sprites() {
  mkdir -p "$1"
  python3 "$here/stages/tuneup.py" "$1"
  python3 "$here/stages/waves.py" "$1"
}

make_video tuneup "$@"
