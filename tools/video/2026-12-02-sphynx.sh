#!/usr/bin/env bash
# A guessing game: a mystery cat changes shape one clue at a time, then turns out to be the Sphynx.
# Writes kitty-tiktok-sphynx.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The clues need the cat part way to a Sphynx, which only this video draws.
draw_sprites() {
  python3 "$here/stages/main.py" "$1"
}

make_video sphynx "$@"
