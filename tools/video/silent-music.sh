#!/usr/bin/env bash
# The silent film's soundtrack on its own, 27.5 seconds: the theme on an old piano, following the story in
# plans/silent.md, with a quiet projector and a faint crackle. Writes silent-film.wav, and silent-film.m4a to
# listen to. With --tune it writes the plain tune's loop instead, as silent-piano. Needs the VSCO 2
# Community Edition samples in ~/oss/VSCO-2-CE, or the folder in VSCO_SAMPLES.
#
#   tools/video/silent-music.sh [--tune] [out-dir]   out-dir is build/video/silent by default
set -euo pipefail
source "$(dirname "$0")/lib.sh"

piece=silent-film-music name=silent-film
if [[ ${1:-} == --tune ]]; then
  piece=silent-music name=silent-piano
  shift
fi
out=${1:-$root/build/video/silent}
mkdir -p "$out"
swiftc -O -D SOUND "$here/shared.swift" "$here"/20*.swift "$here"/sound/*.swift -o "$out/sound"
"$out/sound" "$out" "$piece"
normalise "$out/music.wav" "$out/$name.wav"
ffmpeg -v error -y -i "$out/$name.wav" -c:a aac -b:a 192k "$out/$name.m4a"
echo "$out/$name.m4a"
