#!/usr/bin/env bash
# Renders the Kitty videos for TikTok from a desktop screenshot.
#
#   tools/video/make-video.sh [screenshot] [out-dir]
#
# The screenshot defaults to desktop.webp beside this script, which every posted video uses.
# Another must be a 2x Retina capture of the bottom-left of a desktop, Dock included, at least
# 9:16 wide, and needs the Dock positions in picture/main.swift measured again.
# Writes kitty-tiktok.mp4 (the cat versus the cursor), kitty-tiktok-coats.mp4 (the four coats),
# kitty-tiktok-sphynx.mp4 (a guessing game) and kitty-tiktok-yarn.mp4 (squash with a ball of yarn)
# to out-dir, build/video by default, each with a -no-music copy for adding a sound in TikTok.
# The sound comes from make-sound.sh, which also writes each instrument on its own to out-dir/parts.
set -euo pipefail

if [[ ${1:-} == -h || ${1:-} == --help ]]; then
  sed -n '2,12p' "$0"
  exit 0
fi

root=$(cd "$(dirname "$0")/../.." && pwd)
screenshot=${1:-$root/tools/video/desktop.webp}
out=${2:-$root/build/video}
mkdir -p "$out"

"$root/tools/video/make-sound.sh" "$out" >/dev/null

swiftc -O "$root/tools/video/shared.swift" "$root/tools/video/picture/main.swift" -o "$out/picture"
python3 "$root/tools/video/stages/main.py" "$out/stages"

for video in cursor coats sphynx yarn; do
  suffix=""
  [[ $video == cursor ]] || suffix="-$video"
  "$out/picture" "$root" "$screenshot" "$video" "$out/stages" |
    ffmpeg -v error -y -f rawvideo -pix_fmt rgba -s 1080x1920 -r 30 -i - \
      -c:v libx264 -preset slow -crf 16 -profile:v high -pix_fmt yuv420p "$out/picture$suffix.mp4"
  for version in "kitty-tiktok$suffix:mix$suffix-14" "kitty-tiktok$suffix-no-music:sfx$suffix-14"; do
    name=${version%%:*}
    audio=${version##*:}
    ffmpeg -v error -y -i "$out/picture$suffix.mp4" -i "$out/$audio.wav" -map 0:v -map 1:a \
      -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart "$out/$name.mp4"
    echo "$out/$name.mp4"
  done
done
echo "$out/parts"
