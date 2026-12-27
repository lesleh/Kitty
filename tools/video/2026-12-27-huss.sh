#!/usr/bin/env bash
# Benjie wrecks the listing that gives him away, then the Mac it is on. It is cut to a TikTok sound that is added in
# TikTok's editor at post time, so it writes kitty-tiktok-huss.mp4 to build/video with only its sound effects, which
# play under that sound. It is always 30 frames a second, as every cue is a frame measured from the sound.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

music=false
FPS=30
# Quieter than the other videos, so the effects stay under the voice.
loudness=-28

# The Dock's icons, from this Mac's own apps. They are Apple's, so they stay in the build folder.
draw_sprites() {
  swift "$here/stages/dock-icons.swift" "$1"
}

make_video huss "$@"
