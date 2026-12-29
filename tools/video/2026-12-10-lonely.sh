#!/usr/bin/env bash
# Ginger sleeps all day alone in the rain, to the theme slowed down in a minor key on piano and strings, until a
# calico bursts out of the Critters icon on the drop. Writes kitty-tiktok-lonely.mp4 and a -no-music copy to
# build/video. Needs the VSCO 2 Community Edition samples in ~/oss/VSCO-2-CE, or the folder in VSCO_SAMPLES.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The app's real icon, as the install video renders it, and the sad faces, which the app does not have.
draw_sprites() {
  local developer=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
  mkdir -p "$1"
  "$developer/../Applications/Icon Composer.app/Contents/Executables/ictool" "$here/old-cats/AppIcon.icon" \
    --export-image --output-file "$1/critters-icon.png" --platform macOS --rendition Default \
    --width 512 --height 512 --scale 1 >/dev/null
  python3 "$here/stages/lonely.py" "$1"
}

# Its own score is the point of the video, so the music keeps its level over the effects.
music_gain=0.5
make_video lonely "$@"
