#!/usr/bin/env bash
# "Eat your broccoli." Hazel leaves Benjie with his dinner, and he sneaks a bag of cheese puffs. She is deaf, so she will
# never know, but every crunch shakes the whole Mac. Writes kitty-tiktok-broccoli.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

draw_sprites() {
  python3 "$here/stages/broccoli.py" "$1"
  swift "$here/stages/dock-icons.swift" "$1"
}

make_video broccoli "$@"
