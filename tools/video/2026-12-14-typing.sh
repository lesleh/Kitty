#!/usr/bin/env bash
# Ginger waits by the Messages icon for the calico to text back, and on the drop she bursts out of it onto him.
# Writes kitty-tiktok-typing.mp4 and a -no-music copy to build/video. Needs the VSCO 2 Community Edition samples in
# ~/oss/VSCO-2-CE, or the folder in VSCO_SAMPLES.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The lonely video's sad faces and rain cloud, and the flop and the dive, which the app does not have.
draw_sprites() {
  mkdir -p "$1"
  python3 "$here/stages/lonely.py" "$1"
  python3 "$here/stages/typing.py" "$1"
}

# Its own score is the point of the video, so the music keeps its level over the effects.
music_gain=0.5
make_video typing "$@"
