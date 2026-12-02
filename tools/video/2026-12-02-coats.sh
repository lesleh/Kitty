#!/usr/bin/env bash
# The four coats one at a time, ending on a mystery cat and "which colour next?".
# Writes kitty-tiktok-coats.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
make_video coats "$@"
