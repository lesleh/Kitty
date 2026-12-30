#!/usr/bin/env bash
# Benjie is done with 2026: he shoves the 6 off the year, sits where it was, and Hazel has to bring the 7. Writes
# kitty-tiktok-newyear.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

draw_sprites() {
  python3 "$here/stages/newyear.py" "$1"
  swift "$here/stages/dock-icons.swift" "$1"
}

make_video newyear "$@"
