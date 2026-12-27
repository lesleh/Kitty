#!/usr/bin/env bash
# Benjie asks to go Outside in a pile of permission dialogs, and when the cursor opens the door he looks at it and
# leaves. Writes kitty-tiktok-letmeout.mp4 and a -no-music copy to build/video. The fanfare out of the doorway is part
# of the music, so the -no-music copy does not have it.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The score already sets the theme under the bonks and the fanfare, so it plays as it is.
music_gain=1

# The Dock's icons, from this Mac's own apps. They are Apple's, so they stay in the build folder.
draw_sprites() {
  swift "$here/stages/dock-icons.swift" "$1"
}

make_video letmeout "$@"
