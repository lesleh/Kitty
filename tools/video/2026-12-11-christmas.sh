#!/usr/bin/env bash
# The calico finds out the Christmas tree's baubles are in tune, and plays the theme's Christmas special on them. Writes
# kitty-tiktok-christmas.mp4 to build/video. It has no sound effects, so no -no-music copy. Needs the VSCO 2
# Community Edition samples in ~/oss/VSCO-2-CE, or the folder in VSCO_SAMPLES.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The tree, its baubles and its star, which the app does not have.
draw_sprites() {
  python3 "$here/stages/christmas.py" "$1"
}

effects=false
make_video christmas "$@"
