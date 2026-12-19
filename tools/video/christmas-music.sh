#!/usr/bin/env bash
# The theme's Christmas special on its own: the 20-second loop the Christmas video plays. Writes the music as
# mix-christmas-music-norm.wav at the loudness set in lib.sh, each part in parts/, and christmas-music.mp4: the music over a still of
# the desktop. Needs the VSCO 2 Community Edition samples in ~/oss/VSCO-2-CE, or the folder in VSCO_SAMPLES.
#
#   tools/video/christmas-music.sh [out-dir]   out-dir is build/video/christmas by default
set -euo pipefail
source "$(dirname "$0")/lib.sh"

out=${1:-$root/build/video/christmas}
mkdir -p "$out"
effects=false make_sound christmas-music "$out"
# A looped still overruns -shortest, so the picture is cut to the music's length.
length=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out/mix-christmas-music-norm.wav")
ffmpeg -v error -y -loop 1 -t "$length" -i "$here/desktop.webp" -i "$out/mix-christmas-music-norm.wav" \
  -vf "scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,format=yuv420p" -r 30 \
  -c:v libx264 -tune stillimage -crf 20 -c:a aac -b:a 192k -shortest -movflags +faststart "$out/christmas-music.mp4"
echo "$out/mix-christmas-music-norm.wav"
echo "$out/christmas-music.mp4"
