#!/usr/bin/env bash
# The Critters icon is dragged into the Dock and launched, the cat moves in, and the Settings window shows
# every coat on the drop. Writes kitty-tiktok-install.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The app's real icon, rendered from its Icon Composer document by Xcode's ictool.
draw_sprites() {
  local developer=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
  mkdir -p "$1"
  "$developer/../Applications/Icon Composer.app/Contents/Executables/ictool" "$root/Kitty/AppIcon.icon" \
    --export-image --output-file "$1/critters-icon.png" --platform macOS --rendition Default \
    --width 512 --height 512 --scale 1 >/dev/null
}

make_video install "$@"
