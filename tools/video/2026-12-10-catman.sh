#!/usr/bin/env bash
# A short film, 70 seconds: ginger stalks the calico while she sleeps, and Catman, a black cat in a mask and cape,
# tackles him before he can touch her. She sleeps through all of it. Writes kitty-tiktok-catman.mp4 and a -no-music
# copy to build/video. Needs the VSCO 2 Community Edition samples in ~/oss/VSCO-2-CE, or the folder in VSCO_SAMPLES.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The app's real icon, for the Dock, and the sprites the app does not have.
draw_sprites() {
  local developer=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
  mkdir -p "$1"
  "$developer/../Applications/Icon Composer.app/Contents/Executables/ictool" "$here/old-cats/AppIcon.icon" \
    --export-image --output-file "$1/critters-icon.png" --platform macOS --rendition Default \
    --width 512 --height 512 --scale 1 >/dev/null
  python3 "$here/stages/catman.py" "$1"
}

# Its own score is the point of the video, so the music keeps its level over the effects.
music_gain=0.5
make_video catman "$@"
