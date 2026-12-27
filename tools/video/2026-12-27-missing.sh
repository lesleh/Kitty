#!/usr/bin/env bash
# Benjie puts up a missing poster for a catgirl he has never met, and his human is the reward. Writes
# kitty-tiktok-missing.mp4 and a -no-music copy to build/video. The girl on the poster is a
# drawing, on purpose: she is nobody real.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The drawing on the poster, and the Dock's icons, from this Mac's own apps. The icons are Apple's, so they stay
# in the build folder.
draw_sprites() {
  python3 "$here/stages/missing.py" "$1"
  swift "$here/stages/dock-icons.swift" "$1"
}

make_video missing "$@"
