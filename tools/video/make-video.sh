#!/usr/bin/env bash
# Renders the Kitty video for TikTok from a desktop screenshot.
#
#   tools/video/make-video.sh <screenshot> [out-dir]
#
# The screenshot must be a 2x Retina capture of the bottom-left of a desktop, Dock included,
# at least 9:16 wide. The Dock positions in picture/main.swift are measured from the original one.
# Writes kitty-tiktok.mp4 (music and sound effects) and kitty-tiktok-no-music.mp4 (sound
# effects only, for adding a sound in the TikTok app) to out-dir, build/video by default.
# The sound comes from make-sound.sh, which also writes each instrument on its own to out-dir/parts.
set -euo pipefail

if [[ $# -lt 1 ]]; then
  sed -n '2,10p' "$0"
  exit 2
fi

root=$(cd "$(dirname "$0")/../.." && pwd)
screenshot=$1
out=${2:-$root/build/video}
mkdir -p "$out"

"$root/tools/video/make-sound.sh" "$out" >/dev/null

swiftc -O "$root/tools/video/shared.swift" "$root/tools/video/picture/main.swift" -o "$out/picture"
"$out/picture" "$root" "$screenshot" |
  ffmpeg -v error -y -f rawvideo -pix_fmt rgba -s 1080x1920 -r 30 -i - \
    -c:v libx264 -preset slow -crf 16 -profile:v high -pix_fmt yuv420p "$out/picture.mp4"

for version in "kitty-tiktok:mix-14" "kitty-tiktok-no-music:sfx-14"; do
  name=${version%%:*}
  audio=${version##*:}
  ffmpeg -v error -y -i "$out/picture.mp4" -i "$out/$audio.wav" -map 0:v -map 1:a \
    -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart "$out/$name.mp4"
done

echo "$out/kitty-tiktok.mp4"
echo "$out/kitty-tiktok-no-music.mp4"
echo "$out/parts"
