#!/usr/bin/env bash
# Renders the Kitty video for TikTok from a desktop screenshot.
#
#   tools/video/make-video.sh <screenshot> [out-dir]
#
# The screenshot must be a 2x Retina capture of the bottom-left of a desktop, Dock included,
# at least 9:16 wide. The Dock positions in render.swift are measured from the original one.
# Writes kitty-tiktok.mp4 (music and sound effects) and kitty-tiktok-no-music.mp4 (sound
# effects only, for adding a sound in the TikTok app) to out-dir, build/video by default.
# Also writes each instrument and the sound effects on their own to out-dir/parts.
set -euo pipefail

if [[ $# -lt 1 ]]; then
  sed -n '2,10p' "$0"
  exit 2
fi

root=$(cd "$(dirname "$0")/../.." && pwd)
screenshot=$1
out=${2:-$root/build/video}
mkdir -p "$out"

swiftc -O "$root/tools/video/render.swift" -o "$out/render"

"$out/render" audio "$root" "$screenshot" "$out"
"$out/render" frames "$root" "$screenshot" |
  ffmpeg -v error -y -f rawvideo -pix_fmt rgba -s 1080x1920 -r 30 -i - \
    -c:v libx264 -preset slow -crf 16 -profile:v high -pix_fmt yuv420p "$out/picture.mp4"

# Mix to -14 LUFS, the loudness TikTok plays at, in two passes so the level is even.
normalise() {
  local input=$1 output=$2
  local stats
  stats=$(ffmpeg -hide_banner -i "$input" -af loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json -f null - 2>&1 |
    sed -n '/^{/,/^}/p')
  local measured
  measured=$(python3 -c 'import json,sys; s=json.load(sys.stdin); print(":".join([
    "measured_I="+s["input_i"], "measured_TP="+s["input_tp"], "measured_LRA="+s["input_lra"],
    "measured_thresh="+s["input_thresh"], "offset="+s["target_offset"]]))' <<<"$stats")
  ffmpeg -v error -y -i "$input" -af "loudnorm=I=-14:TP=-1.5:LRA=11:linear=true:$measured" -ar 48000 "$output"
}

ffmpeg -v error -y -i "$out/music.wav" -i "$out/sfx.wav" \
  -filter_complex "[0]volume=0.5[m];[m][1]amix=inputs=2:normalize=0" "$out/mix.wav"
normalise "$out/mix.wav" "$out/mix-14.wav"
normalise "$out/sfx.wav" "$out/sfx-14.wav"

# Each instrument on its own, turned up to the same loudness so each one is easy to hear.
mkdir -p "$out/parts"
for part in drums bass chords melody; do
  normalise "$out/stems/$part.wav" "$out/parts/$part.wav"
done
cp "$out/sfx-14.wav" "$out/parts/effects.wav"

for version in "kitty-tiktok:mix-14" "kitty-tiktok-no-music:sfx-14"; do
  name=${version%%:*}
  audio=${version##*:}
  ffmpeg -v error -y -i "$out/picture.mp4" -i "$out/$audio.wav" -map 0:v -map 1:a \
    -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart "$out/$name.mp4"
done

echo "$out/kitty-tiktok.mp4"
echo "$out/kitty-tiktok-no-music.mp4"
echo "$out/parts"
