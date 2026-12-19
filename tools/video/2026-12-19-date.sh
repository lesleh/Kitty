#!/usr/bin/env bash
# Benjie swipes through cats on a dating app, matches with a Siamese, and dresses up for the date, which turns out
# to be a fish. Writes kitty-tiktok-date.mp4 and kitty-tiktok-date-no-music.mp4 to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The suit, the Siamese, the fish, the phone and heart eyes.
draw_sprites() {
  mkdir -p "$1"
  python3 "$here/stages/date.py" "$1"
}

make_video date "$@"
