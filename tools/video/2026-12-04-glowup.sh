#!/usr/bin/env bash
# A deadpan go at improving the sleeping cat: the old pose is picked apart, deleted and rebuilt one shape a
# beat, and the verdict on the drop is "marginally".
# Writes kitty-tiktok-glowup.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The old sleeping pose and the new one part built, which only this video draws.
draw_sprites() {
  python3 "$here/stages/glowup.py" "$1"
}

make_video glowup "$@"
