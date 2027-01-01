#!/usr/bin/env bash
# Makes a contact sheet of a rendered video, to check it frame by frame: a frame every third of a second, 6 to
# a row, so each row is one 2-second bar of the music.
#
#   tools/video/sheet.sh <video> [sheet.png]
#
# The sheet goes to build/video/<video name>-sheet.png by default.
#
# TikTok publishes safe areas only for ads. The red bands are covered on every post: the top 250px, the bottom
# 320px and the right 170px. The top and right were measured from a post on the user's phone on 1 January 2027.
# The yellow outline is the clear area of the In-Feed ad layout, moved in to clear the red. A long caption can
# reach anything outside it.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
video=$1
name=$(basename "${video%.*}")
sheet=${2:-$root/build/video/$name-sheet.png}
columns=6

size=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=s=x:p=0 "$video")
if [[ $size != 1080x1920 ]]; then
  echo "Expected a 1080x1920 video, got $size: $video" >&2
  exit 1
fi
duration=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$video")
rows=$(awk -v d="$duration" -v c=$columns 'BEGIN { n = int(d * 3 + 0.5); print int((n + c - 1) / c) }')

covered=red@0.35
clear=yellow@0.9
boxes=(
  "0:0:1080:250:$covered"     # top: the search bar, or the Following and For You tabs
  "0:1600:1080:320:$covered"  # bottom: username, caption and sound
  "910:250:170:1350:$covered" # right: like, comment, share
  # The outline of the area that stays clear in the ad layout, narrower beside the buttons.
  "120:260:798:8:$clear"
  "120:260:8:1008:$clear"
  "120:1260:668:8:$clear"
  "910:260:8:588:$clear"
  "780:840:138:8:$clear"
  "780:840:8:428:$clear"
)
filters=fps=3
for box in "${boxes[@]}"; do
  IFS=: read -r x y w h colour <<<"$box"
  filters+=",drawbox=x=$x:y=$y:w=$w:h=$h:color=$colour:t=fill"
done
filters+=",scale=270:-2,tile=${columns}x$rows:padding=24:color=white"

mkdir -p "$(dirname "$sheet")"
ffmpeg -v error -y -i "$video" -vf "$filters" -frames:v 1 -update 1 "$sheet"
echo "$sheet"
