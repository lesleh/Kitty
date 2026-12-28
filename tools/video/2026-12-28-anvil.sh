#!/usr/bin/env bash
# A pair of scissors threatens to drop an anvil on Benjie unless you follow. He thinks he is being helped. Writes
# kitty-tiktok-anvil.mp4 and a -no-music copy to build/video. Runs 16.8 seconds and ends, rather than looping.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The score sets its own levels, from the dark bars to the silence before the jump, so it plays as it is.
music_gain=1

draw_sprites() {
  python3 "$here/stages/anvil.py" "$1"
}

make_video anvil "$@"
