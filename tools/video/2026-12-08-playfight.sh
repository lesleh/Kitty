#!/usr/bin/env bash
# A photo of the real calico and ginger asleep carries the hook "now I can watch my cats play fight while I'm
# working", then the pixel pair play fight on the Dock, and it loops back to the photo. Writes
# kitty-tiktok-playfight.mp4 and a -no-music copy to build/video.
#
#   tools/video/2026-12-08-playfight.sh <photo> [screenshot] [out-dir]
#   tools/video/2026-12-08-playfight.sh --sound [out-dir]
#
# The photo is not in the repo: this script works from a copy in the build folder.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

if [[ ${1:-} != --sound ]]; then
  if [[ $# -lt 1 || $1 == -h || $1 == --help ]]; then
    sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
  fi
  photo=$1
  shift
fi

# The photo, as a PNG the picture can read.
draw_sprites() {
  mkdir -p "$1/playfight"
  ffmpeg -v error -y -i "$photo" "$1/playfight/photo.png"
}

make_video playfight "$@"
