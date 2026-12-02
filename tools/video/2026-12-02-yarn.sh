#!/usr/bin/env bash
# The cat plays squash with a ball of yarn against the edge of the screen, then swats it on the drop.
# Writes kitty-tiktok-yarn.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
make_video yarn "$@"
