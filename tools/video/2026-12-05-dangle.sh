#!/usr/bin/env bash
# The cat hangs from the cursor by the scruff and swings, a rewind shows how stiff it used to be, and the drop
# swings it across the Dock. Writes kitty-tiktok-dangle.mp4 and a -no-music copy to build/video.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

make_video dangle "$@"
