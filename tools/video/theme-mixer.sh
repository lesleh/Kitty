#!/usr/bin/env bash
# The theme mixer: a page that loops every variation of the theme's parts in sync, so you can switch drums, bass,
# chords and melody while it plays and choose by ear. The variations are in mixer/variations.swift.
#
#   tools/video/theme-mixer.sh [out-dir]   writes the parts to out-dir (build/video/mixer by default), then serves
#                                           the page at http://127.0.0.1:8765 until you stop it
#
# Set PORT for another port, or SERVE=false to write the files without serving them.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

out=${1:-$root/build/video/mixer}
mkdir -p "$out/raw" "$out/stems"
swiftc -O -D SOUND -D MIXER "$here/shared.swift" "$here"/20*.swift "$here"/sound/*.swift "$here"/mixer/*.swift \
  -o "$out/mixer"
"$out/mixer" "$out/raw"

# Each option plays at the loudness of the theme's own part, the first in its row, so a comparison is about the
# sound and not the level. Floating-point files keep the raised ones from clipping.
# The list comes in on file descriptor 3, because ffmpeg reads standard input and would swallow it.
while read -r reference id <&3; do
  gain=$(python3 -c 'import sys; print(float(sys.argv[1]) - float(sys.argv[2]))' \
    "$(loudness_of "$out/raw/$reference.wav")" "$(loudness_of "$out/raw/$id.wav")")
  ffmpeg -nostdin -v error -y -i "$out/raw/$id.wav" -ac 1 -af "volume=${gain}dB" -c:a pcm_f32le "$out/stems/$id.wav"
done 3< <(python3 -c 'import json, sys
for row in json.load(open(sys.argv[1])):
    ids = [o["id"] for o in row["options"]]
    for i in ids: print(ids[0], i)' "$out/raw/parts.json")
cp "$out/raw/parts.json" "$here/mixer/index.html" "$out/"

if ${SERVE:-true}; then
  echo "Open http://127.0.0.1:${PORT:-8765}, and press Ctrl-C to stop."
  python3 -m http.server "${PORT:-8765}" --bind 127.0.0.1 --directory "$out"
fi
