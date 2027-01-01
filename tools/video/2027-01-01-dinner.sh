#!/usr/bin/env bash
# Dinner: Benjie wants the drumstick. He asks nicely once, and then he goes to war for it.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The Dock's icons, from this Mac's own apps. They are Apple's, so they stay in the build folder.
draw_sprites() {
  swift "$here/stages/dock-icons.swift" "$1"
  python3 "$here/stages/dinner.py" "$1"
}

# The score carries the whole chase, so it is louder than the effects.
music_under=-4
make_video dinner "$@"
