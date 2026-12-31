#!/usr/bin/env bash
# Puts the first 3 seconds of one or more videos on a sheet, one video to a row, to judge an opening or choose
# between several. A frame every half second, silent and about as big as a thumb, which is how a stranger meets it.
#
#   tools/video/opening.sh <sheet.png> <video>...
#
# Get an opening to test, without making the whole video, with: tools/video/<date>-<video>.sh --opening
set -euo pipefail

if [[ $# -lt 2 ]]; then
  sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
fi
sheet=$1
shift
rows=$(mktemp -d)
trap 'rm -rf "$rows"' EXIT

inputs=()
for video in "$@"; do
  row=$rows/${#inputs[@]}.png
  ffmpeg -v error -y -i "$video" -t 3 \
    -vf "select='isnan(prev_selected_t)+gte(t-prev_selected_t,0.499)',scale=180:320,tile=6x1:padding=6:color=white" -frames:v 1 -update 1 "$row"
  inputs+=(-i "$row")
done

if [[ $# -eq 1 ]]; then
  cp "$rows/0.png" "$sheet"
else
  ffmpeg -v error -y "${inputs[@]}" -filter_complex "vstack=inputs=$#" -frames:v 1 -update 1 "$sheet"
fi
echo "$sheet"
