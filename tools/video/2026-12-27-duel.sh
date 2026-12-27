#!/usr/bin/env bash
# The play fight video, remade as a kung fu film: the calico and ginger duel by moonlight for the one warm spot, the
# router, then it smash cuts to 2 tiny cats patting each other on a Dock. Writes kitty-tiktok-duel.mp4 and
# kitty-tiktok-duel-no-music.mp4 to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The router and the ball of paper, and the flat ears from the tuneup video.
draw_sprites() {
  mkdir -p "$1"
  python3 "$here/stages/duel.py" "$1"
  python3 "$here/stages/tuneup.py" "$1"
}

make_video duel "$@"
