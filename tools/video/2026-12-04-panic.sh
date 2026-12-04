#!/usr/bin/env bash
# How to make music panic, in 4 steps: the theme turns into the mouse chase's music one change at a time, and
# the cat reacts to each.
# Writes kitty-tiktok-panic.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
make_video panic "$@"
