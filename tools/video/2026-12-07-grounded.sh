#!/usr/bin/env bash
# The cat no longer floats in mid-air: let go, he falls back onto the Dock. He is dragged against the Dock's
# end, shuffles over as it shrinks, and is dropped from the top of the screen on the drop. Writes
# kitty-tiktok-grounded.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

make_video grounded "$@"
