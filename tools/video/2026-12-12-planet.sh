#!/usr/bin/env bash
# Desktop Planet, a nature documentary, 100 seconds: ginger sleeps, stalks the mouse through pixel grass, pounces,
# chases it and misses by one pixel. Writes kitty-tiktok-planet.mp4 and a -no-music copy to build/video. Needs the
# VSCO 2 Community Edition samples in ~/oss/VSCO-2-CE, or the folder in VSCO_SAMPLES.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The grass, the stalk, the wiggle, the chase and the close-ups, which the app does not have.
draw_sprites() {
  python3 "$here/stages/planet.py" "$1"
}

make_video planet "$@"
