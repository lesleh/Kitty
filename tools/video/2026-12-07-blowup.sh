#!/usr/bin/env bash
# The cat pats a heart bar stuck at 5 likes in 200 views until the drop fills it, and he blows up into his own
# pixels, then puts himself back together. Writes kitty-tiktok-blowup.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

make_video blowup "$@"
