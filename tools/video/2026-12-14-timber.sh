#!/usr/bin/env bash
# Ginger climbs the Christmas tree for the star while the calico plays its baubles, and it comes down. Writes
# kitty-tiktok-timber.mp4 and kitty-tiktok-timber-no-music.mp4 to build/video. Needs the VSCO 2 Community Edition
# samples in ~/oss/VSCO-2-CE, or the folder in VSCO_SAMPLES.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The tree, its baubles and star, the hat and the antlers, which the app does not have.
draw_sprites() {
  python3 "$here/stages/timber.py" "$1"
}

# Its own score is the point of the video, so the music keeps its level over the effects.
music_gain=0.5
make_video timber "$@"
