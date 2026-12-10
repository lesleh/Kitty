#!/usr/bin/env bash
# Me when I find out real instrument samples are free: instruments pile up on the Dock to the theme played by a
# band of recorded instruments, until the cursor drags all 5 GB of them into the Trash. Writes
# kitty-tiktok-band.mp4 and a -no-music copy to build/video. Needs the VSCO 2 Community Edition samples in
# ~/oss/VSCO-2-CE, or the folder in VSCO_SAMPLES.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The instruments, which the app does not have.
draw_sprites() {
  python3 "$here/stages/band.py" "$1"
}

make_video band "$@"
