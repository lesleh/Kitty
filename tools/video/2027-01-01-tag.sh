#!/usr/bin/env bash
# Tag: a mouse is stalked at night by something huge that only wants to boop him.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The Dock's icons, from this Mac's own apps. They are Apple's, so they stay in the build folder.
draw_sprites() {
  swift "$here/stages/dock-icons.swift" "$1"
  python3 "$here/stages/dinner.py" "$1"
  python3 "$here/stages/tag.py" "$1"
}

# The score is the theme all through, and it carries the stalk, so it is louder than the usual music.
music_under=-2
make_video tag "$@"
