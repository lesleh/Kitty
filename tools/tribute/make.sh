#!/usr/bin/env bash
# Makes the Hazel portrait tribute video from the photo of the painting and the reference photo.
#
#     tools/tribute/make.sh <painting.jpg> <reference.jpg>
#
# Everything goes in build/tribute. The videos and the music end up in build/tribute/out.
set -euo pipefail

painting=$1
reference=$2
here=$(cd "$(dirname "$0")" && pwd)
work="$here/../../build/tribute"
mkdir -p "$work/out" "$work/text"

if [ ! -x "$work/.venv/bin/python" ]; then
  python3 -m venv "$work/.venv"
  "$work/.venv/bin/pip" install --quiet numpy==2.5.5 opencv-python-headless==5.1.0.95
fi
python="$work/.venv/bin/python"

"$python" "$here/prepare.py" "$painting" "$work"
"$python" "$here/align.py" "$reference" "$work"
"$python" "$here/music.py" "$work/out/music.wav"
swift "$here/text.swift" "$work/text"
"$python" "$here/render.py" "$work" --text-dir "$work/text"
"$python" "$here/render.py" "$work" --text-dir "$work/text" --reveal tiles --name hazel-tribute-v2
