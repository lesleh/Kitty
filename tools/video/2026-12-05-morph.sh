#!/usr/bin/env bash
# The real app, filmed on a phone, flattens into the rendered video of the same take, and tilts back into the
# footage before the loop. Writes kitty-tiktok-morph.mp4 and a -no-music copy to build/video.
#
#   tools/video/2026-12-05-morph.sh <footage.mov> <screenshot.png> [out-dir]
#
# The footage is the phone's recording of the take that scripts/film.sh played, whose log is morph/take.jsonl.
# The screenshot is the filming Mac's whole screen with the Dock hidden, taken soon after, for the desktop the
# render draws. Neither is in the repo: this script works from copies in the build folder.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

if [[ $# -lt 2 || $1 == -h || $1 == --help ]]; then
  sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
fi
footage=$1
whole_screen=$2
shift 2

# The screenshot, and the footage frames the video uses, as JPEGs with their times in the clip, and how the
# phone saw the screen in each, from morph/track.swift.
draw_sprites() {
  local work=$1/morph
  rm -rf "$work"
  mkdir -p "$work/frames"
  ffmpeg -v error -y -i "$whole_screen" "$work/desktop.png"

  local frames="select='between(t,2.8,7.0)'"
  ffmpeg -hide_banner -y -i "$footage" -vf "$frames,showinfo" -fps_mode passthrough -q:v 2 \
    "$work/frames/%03d.jpg" 2>&1 | sed -n 's/.*pts_time:\([0-9.]*\).*/\1/p' >"$work/times.txt"
  ffmpeg -v error -y -i "$footage" -vf "$frames" -fps_mode passthrough -f rawvideo -pix_fmt gray \
    "$work/frames.gray"
  ffmpeg -v error -y -ss 3.45 -i "$footage" -frames:v 1 -f rawvideo -pix_fmt gray "$work/reference.gray"

  swiftc -O "$here/morph/track.swift" -o "$work/track"
  "$work/track" "$root" "$work/reference.gray" "$work/times.txt" \
    <"$work/frames.gray" >"$work/track.txt"
  rm "$work/frames.gray" "$work/reference.gray"
}

make_video morph "$here/desktop.webp" "$@"
