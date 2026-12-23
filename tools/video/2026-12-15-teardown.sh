#!/usr/bin/env bash
# How the videos are made, in 60 seconds, on the knock video played 3 times: the parts, the picture, then the
# timing and the sound. Writes kitty-tiktok-teardown.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The knock video's Dock icons, from this Mac's own apps. They are Apple's, so they stay in the build folder.
draw_sprites() {
  swift "$here/stages/dock-icons.swift" "$1"
}

make_video teardown "$@"
