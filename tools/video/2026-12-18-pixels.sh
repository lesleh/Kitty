#!/usr/bin/env bash
# What the pixel cat is made of: the camera pushes in to one pixel, shows its red, green and blue lights, then the
# cat is drawn again a row at a time. Writes kitty-tiktok-pixels.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

make_video pixels "$@"
