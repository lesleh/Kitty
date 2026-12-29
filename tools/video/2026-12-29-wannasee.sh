#!/usr/bin/env bash
# "My cat got a makeover. Wanna see?" The lights come up on an old photo, then the real one turns up late. Writes
# kitty-tiktok-wannasee.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The score sets its own levels: a build, a fanfare that gives up, the theme for the glamour shot, then nothing.
music_gain=1

draw_sprites() {
  python3 "$here/stages/wannasee.py" "$1"
  swift "$here/stages/dock-icons.swift" "$1"
}

make_video wannasee "$@"
