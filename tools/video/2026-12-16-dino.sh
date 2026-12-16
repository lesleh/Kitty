#!/usr/bin/env bash
# Ginger stomps on the Dock in a dinosaur onesie while the calico looks on, fed up. It is cut to a TikTok sound that
# is added in TikTok's editor at post time, so it writes kitty-tiktok-dino.mp4 to build/video with only its sound
# effects, which play under that sound.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

music=false

# The onesie, over ginger's sit and knead frames.
draw_sprites() {
  mkdir -p "$1"
  python3 "$here/stages/dino.py" "$1"
}

make_video dino "$@"
