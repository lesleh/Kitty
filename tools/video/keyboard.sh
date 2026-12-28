#!/usr/bin/env bash
# Puts a cat from the app onto the keys of a real MacBook keyboard, in a photo or a video, as if it hopped out of
# the screen. Works from any camera position. A video's camera is followed frame by frame.
#
#   tools/video/keyboard.sh <photo-or-video> [out-file] [options]
#
# The out-file is build/keyboard/<name>-cat.jpg or .mp4 by default. A -check.png beside it shows the keys it
# found in green, labels it read but did not trust in red, upright posts in yellow, and in cyan the part of the
# screen whose light colours the cat's edges.
#
# Options, all optional:
#   --at 6.75,2.6       where the feet stand, in key units: along the rows from the left edge, and from the
#                       function row towards you (2 is the QWERTY row, 3 the ASDF row). Between G and H by default.
#   --size 2.6          the cat's height in keys. The app draws it about 1.35 keys tall on screen.
#   --pose sit-0        a sprite frame, or an animation such as sit, whose frames play in turn
#   --act pat           a timed scene from the app, for a video: pat (a hop and a heart), jump or pounce
#   --coat ginger       ginger, calico, black, brown-tabby or sphynx
#   --eyes auto         open, happy, closed or none. auto draws the app's eyes on poses drawn without them.
#   --lift 0            keys above the keyboard, for a hop
#   --tilt 19           degrees the screen leans back from upright. The cat leans the same way.
#   --facing screen     screen keeps the cat parallel to the screen, camera turns it to face the camera
#   --focal35 <mm>      the lens, in 35 mm terms, when the keys cannot show it (a straight-on shot)
#   --keys points.json  key labels and pixels, such as {"G": [535, 1878], ...}, when the labels cannot be read
#   --smooth 1          frames of smoothing on the tracked camera, for a video
#   --sprite-fps 3      frames a second for an animation
#   --motion-blur 1     how much of the camera's blur, measured from the key labels' edges, the cat gets: 0 for none
#   --audio score       for a video: score plays the theme with the act's sound effects, and also writes a
#                       -no-music copy with only the effects. phone keeps the clip's own sound. none is silent.
#
# Needs ffmpeg for video. The first frame's key labels must be readable: lit, in focus and not covered.
set -euo pipefail

if [[ $# -lt 1 || $1 == -h || $1 == --help ]]; then
  sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
fi

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
input=$1
shift
name=$(basename "${input%.*}")
case ${input##*.} in
  jpg | jpeg | JPG | JPEG | png | PNG | heic | HEIC | webp | WEBP) kind=photo ext=jpg ;;
  *) kind=video ext=mp4 ;;
esac
out=$root/build/keyboard/$name-cat.$ext
if [[ $# -gt 0 && $1 != --* ]]; then
  out=$1
  shift
fi

work=$root/build/keyboard/$name
mkdir -p "$work" "$(dirname "$out")"
swiftc -O "$root"/tools/video/keyboard/*.swift -o "$root/build/keyboard/keyboard"
keyboard=$root/build/keyboard/keyboard

if [[ $kind == photo ]]; then
  "$keyboard" photo "$root" "$input" "$out" "$@"
  echo "$out"
  exit 0
fi

# The first frame, the way the video plays: ffmpeg turns a phone's sideways frames upright, so the size comes
# from a decoded frame rather than from the file.
ffmpeg -v error -y -i "$input" -frames:v 1 "$work/first.png"
size=$(ffprobe -v error -show_entries stream=width,height -of csv=s=x:p=0 "$work/first.png")
fps=$(ffprobe -v error -select_streams v:0 -show_entries stream=avg_frame_rate \
  -of default=noprint_wrappers=1:nokey=1 "$input" | head -n 1)
calibrate_options=()
for ((i = 1; i <= $#; i++)); do
  if [[ ${!i} == --keys ]]; then
    next=$((i + 1))
    calibrate_options=(--keys "${!next}")
  fi
done
"$keyboard" calibrate "$work/first.png" "$work" ${calibrate_options[@]+"${calibrate_options[@]}"}
cp "$work/check.png" "${out%.*}-check.png"
ffmpeg -v error -i "$input" -f rawvideo -pix_fmt gray - | "$keyboard" track "$work"

# Everything but --keys and --audio goes to render.
render_options=()
audio=score
while [[ $# -gt 0 ]]; do
  case $1 in
    --keys) ;;
    --audio) audio=$2 ;;
    *) render_options+=("$1" "$2") ;;
  esac
  shift 2
done
case $audio in
  score | phone | none) ;;
  *)
    echo "--audio is score, phone or none" >&2
    exit 2
    ;;
esac
rate=$(python3 -c 'import sys; n, d = sys.argv[1].split("/"); print(float(n) / float(d))' "$fps")
ffmpeg -v error -i "$input" -f rawvideo -pix_fmt rgb24 - |
  "$keyboard" render "$root" "$work" --fps "$rate" ${render_options[@]+"${render_options[@]}"} |
  ffmpeg -v error -y -f rawvideo -pix_fmt rgb24 -s "$size" -r "$fps" -i - \
    -c:v libx264 -preset slow -crf 16 -pix_fmt yuv420p -movflags +faststart "$work/picture.mp4"

# Puts a sound file, or the clip's own sound, under the picture.
mux() {
  local sound=$1 file=$2
  ffmpeg -v error -y -i "$work/picture.mp4" -i "$sound" -map 0:v -map '1:a:0?' -c:v copy -c:a aac -b:a 192k \
    -shortest -movflags +faststart "$file"
}
case $audio in
  none) cp "$work/picture.mp4" "$out" ;;
  phone) mux "$input" "$out" ;;
  score)
    # The videos' own sound step, with the cues the render wrote.
    # shellcheck source=tools/video/lib.sh
    source "$root/tools/video/lib.sh"
    export KEYBOARD_CUES=$work/cues.txt
    make_sound keyboard "$work/sound"
    mux "$work/sound/mix-keyboard-norm.wav" "$out"
    mux "$work/sound/sfx-keyboard-norm.wav" "${out%.*}-no-music.mp4"
    echo "${out%.*}-no-music.mp4"
    ;;
esac
echo "$out"
