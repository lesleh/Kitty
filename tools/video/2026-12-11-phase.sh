#!/usr/bin/env bash
# My cat is going through a phase. Ginger and his sister play the theme as pop punk on the Dock, she on drums and he
# on guitar, and on the chorus drop he lands emo. Writes kitty-tiktok-phase.mp4 and a -no-music copy to build/video.
# Needs the sample libraries listed in sound/rock.swift in ~/oss, or the folder in ROCK_SAMPLES, and the VSCO 2
# Community Edition samples for the sample loader.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# The drum kit, the guitar and the fringe, which the app does not have.
draw_sprites() {
  python3 "$here/stages/phase.py" "$1"
}

# Its own score is the point of the video, so the music keeps its level over the effects.
music_gain=0.5
make_video phase "$@"
