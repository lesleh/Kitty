#!/usr/bin/env bash
# Writes the Swift reference output that the composer's checks compare against, for one video:
#
#   build/composer-reference/<video>/scene.jsonl   each frame's shot, one line of JSON each
#   build/composer-reference/<video>/frames/       each frame as a PNG, about 1 GB for 20 seconds
#   build/composer-reference/<video>/golden.json   the maths helpers' results and the caption layout
#
# The frames are at 30 a second, as the composer draws them. Film grain is left out, because the composer cannot
# reproduce Core Image's random generator.
#
#   tools/composer/reference.sh <video>
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
video=${1:?usage: reference.sh <video>}
base=$root/build/composer-reference
out=$base/$video
here=$root/tools/video

mkdir -p "$out/frames" "$base/stages"
if [[ -f $here/stages/$video.py ]]; then
  python3 "$here/stages/$video.py" "$base/stages"
fi
swiftc -O -D PICTURE -D REFERENCE "$here/shared.swift" "$here"/20*.swift "$here"/picture/*.swift \
  "$root/Kitty/Engine/Dangle.swift" "$root/Kitty/Engine/Clamped.swift" -o "$base/picture"

# The composer ports videos from before Benjie and Hazel were redrawn, so they look as they did then.
export OLD_CATS=1
rm -f "$out"/frames/*.png
args=("$root" "$here/desktop.webp" "$video" "$base/stages")
FPS=30 GRAIN=0 DUMP="$out/scene.jsonl" PNG="$out/frames" "$base/picture" "${args[@]}"
FPS=30 GOLDEN="$out/golden.json" "$base/picture" "${args[@]}"
echo "$out"
