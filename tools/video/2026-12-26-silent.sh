#!/usr/bin/env bash
# The Tiny Train: a sepia silent film, 27.5 seconds, with title cards and a live piano. Its story is in
# plans/silent.md. The piano needs the VSCO 2 Community Edition samples in ~/oss/VSCO-2-CE, or the folder in
# VSCO_SAMPLES. The whole soundtrack is the music, so there is no -no-music copy.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

effects=false

draw_sprites() {
  mkdir -p "$1"
  python3 "$here/stages/silent.py" "$1"
}

make_video silent "$@"
