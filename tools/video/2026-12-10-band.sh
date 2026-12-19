#!/usr/bin/env bash
# Did you know you can get free instrument samples? Ginger jams on the Dock to the theme played by a band of recorded
# instruments, as each of its 13 instruments lands round him when it starts to play. Writes kitty-tiktok-band.mp4
# and a -no-music copy to build/video. Needs the VSCO 2 Community Edition samples in ~/oss/VSCO-2-CE, or the folder
# in VSCO_SAMPLES.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The instruments, which the app does not have.
draw_sprites() {
  python3 "$here/stages/band.py" "$1"
}

# Its own score is the point of the video, so the music keeps its level over the effects.
music_gain=0.5
make_video band "$@"
