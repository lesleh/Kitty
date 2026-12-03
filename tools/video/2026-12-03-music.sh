#!/usr/bin/env bash
# How the theme is built: the tempo, chords, arpeggio, drums, bass and tune, each alone, then all together
# through the drop. Every sound is music, so there is no -no-music copy. Writes kitty-tiktok-music.mp4 to
# build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
effects=false make_video music "$@"
