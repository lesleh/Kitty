#!/usr/bin/env bash
# Makes the music and sound effects for the Kitty TikTok videos, without the pictures.
#
#   tools/video/make-sound.sh [out-dir]
#
# Writes to out-dir, build/video by default. The cursor video's files have no suffix, and the
# other videos' end in -coats, -sphynx and -yarn:
#   mix-14.wav, mix-coats-14.wav, ...   the music and sound effects mixed, at -14 LUFS
#   sfx-14.wav, sfx-coats-14.wav, ...   the sound effects alone, at -14 LUFS
#   parts/       each instrument and the cursor video's sound effects on their own, each at -14 LUFS
#   audacity/    an Audacity project of the music in bars and the cursor video's sound effects
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
out=${1:-$root/build/video}
mkdir -p "$out"

swiftc -O "$root/tools/video/shared.swift" "$root/tools/video/sound/main.swift" -o "$out/sound"
"$out/sound" "$out"

# Sets a file to -14 LUFS, the loudness TikTok plays at, in two passes so the level is even. The
# -2 dB peak limit leaves room for the AAC encoder, which can push peaks a little higher.
normalise() {
  local input=$1 output=$2
  local stats
  stats=$(ffmpeg -hide_banner -i "$input" -af loudnorm=I=-14:TP=-2:LRA=11:print_format=json -f null - 2>&1 |
    sed -n '/^{/,/^}/p')
  local measured
  measured=$(python3 -c 'import json,sys; s=json.load(sys.stdin); print(":".join([
    "measured_I="+s["input_i"], "measured_TP="+s["input_tp"], "measured_LRA="+s["input_lra"],
    "measured_thresh="+s["input_thresh"], "offset="+s["target_offset"]]))' <<<"$stats")
  ffmpeg -v error -y -i "$input" -af "loudnorm=I=-14:TP=-2:LRA=11:linear=true:$measured" -ar 48000 "$output"
}

for suffix in "" "-coats" "-sphynx" "-yarn"; do
  ffmpeg -v error -y -i "$out/music.wav" -i "$out/sfx$suffix.wav" \
    -filter_complex "[0]volume=0.5[m];[m][1]amix=inputs=2:normalize=0" "$out/mix$suffix.wav"
  normalise "$out/mix$suffix.wav" "$out/mix$suffix-14.wav"
  normalise "$out/sfx$suffix.wav" "$out/sfx$suffix-14.wav"
done

mkdir -p "$out/parts"
for part in drums bass chords melody transitions; do
  normalise "$out/stems/$part.wav" "$out/parts/$part.wav"
done
cp "$out/sfx-14.wav" "$out/parts/effects.wav"

echo "$out/mix-14.wav"
echo "$out/mix-coats-14.wav"
echo "$out/mix-sphynx-14.wav"
echo "$out/mix-yarn-14.wav"
echo "$out/parts"
echo "$out/audacity/kitty-music.aup"
