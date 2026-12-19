#!/usr/bin/env bash
# Builds the player bundle into tools/composer/dist-player, with each ported video's sound, and copies it to the
# folder given, such as the playground site's public/kitty-composer. Needs ffmpeg, like the videos' scripts.
#
#   tools/composer/player.sh [destination]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
out=$here/dist-player

cd "$here"
npx vite build --config vite.player.config.ts
mkdir -p "$out/sound"
# Every ported video in src/videos/index.ts but the test card, which has no sound.
videos=(coats)
for video in "${videos[@]}"; do
  script=$(ls "$root"/tools/video/20*-"$video".sh)
  sound=$root/build/composer-sound/$video
  "$script" --sound "$sound"
  suffix=$([[ $video == cursor ]] || echo "-$video")
  # AAC at 128 kbit/s, which every browser plays: about 300 KB for a 20-second video.
  ffmpeg -v error -y -i "$sound/mix$suffix-norm.wav" -c:a aac -b:a 128k "$out/sound/$video.m4a"
done
if [[ -n ${1:-} ]]; then
  # Replaces only an earlier copy of the bundle, never some other folder.
  if [[ -e $1 && ! -f $1/player.js ]]; then
    echo "$1 is not an earlier copy of the player bundle, so player.sh will not replace it." >&2
    exit 1
  fi
  rm -rf "$1"
  cp -R "$out" "$1"
  echo "$1"
else
  echo "$out"
fi
