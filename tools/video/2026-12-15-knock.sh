#!/usr/bin/env bash
# Ginger knocks the apps off a Dock of the Mac's defaults into a pile on the screen's bottom edge, all but Finder,
# which keeps bouncing back. Writes kitty-tiktok-knock.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The Dock's icons, from this Mac's own apps. They are Apple's, so they stay in the build folder.
draw_sprites() {
  swift "$here/stages/dock-icons.swift" "$1"
}

make_video knock "$@"
