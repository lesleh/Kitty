# Shared steps for the TikTok videos' scripts, which source this file and call make_video with their
# video's name. Each script makes only its own video.
#
#   tools/video/<date>-<video>.sh [screenshot] [out-dir]   the video, and a copy with only the sound effects
#   tools/video/<date>-<video>.sh --sound [out-dir]        only the sound, which takes a few seconds
#   tools/video/<date>-<video>.sh --opening [out-dir]      only the first 3 seconds, silent, to test the opening
#                                                          with opening.sh before the rest is made
#
# A script whose video has no sound effects sets effects=false before calling make_video, and gets no
# -no-music copy. A script whose video is cut to a TikTok sound, added in TikTok's editor, sets music=false:
# its video's audio is only its sound effects, or none if it also sets effects=false.
# A script whose score is the point of its video sets music_gain=0.5, so its music is not set under the
# effects. See music_gain_for.
#
# The screenshot defaults to desktop.webp beside this file, which every posted video uses. Another must be a
# 2x Retina capture of the bottom-left of a desktop, Dock included, at least 9:16 wide, and needs the Dock
# positions in picture/settings.swift measured again. out-dir is build/video by default.
#
# Benjie and Hazel, the ginger and calico cats, were redrawn on 28 December 2026. A script dated up to then gets them as
# they used to look, from old-cats/, so its video comes out as it was posted. Any other script gets the app's cats. A
# script can set old_cats=true or old_cats=false to choose.
#
# WARNING: videos dated up to 29 December 2026 may have the wrong sprites. Benjie got a new body that day, with bigger
# frames and more of them, and those videos were made for the old one. Do not base a new video on one of them without
# updating its sprites, positions and frame counts. Those scripts print a warning. A new script dated 29 December 2026
# that is made for the new body sets new_benjie=true to turn it off. Hazel got her new body on 1 January 2027. The videos
# made with her in between, newyear and broccoli, have been updated for it, so they no longer come out as they were posted.
#
# FPS sets the frame rate, 60 by default. The videos made up to 20 December 2026 were made at 30, and FPS=30
# makes them as they were first made, such as FPS=30 tools/video/2026-12-07-blowup.sh.

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
here=$root/tools/video

# The loudness every video's sound is set to, in LUFS. Quieter than the -14 TikTok plays most posts at, so the
# videos are easy to listen to. The user chose it on 19 December 2026.
loudness=-18

# Sets a file to $loudness, in two passes so the level is even. The -2 dB peak limit leaves room for the AAC
# encoder, which can push peaks a little higher.
normalise() {
  local input=$1 output=$2
  local stats
  stats=$(ffmpeg -hide_banner -i "$input" -af "loudnorm=I=$loudness:TP=-2:LRA=11:print_format=json" -f null - 2>&1 |
    sed -n '/^{/,/^}/p')
  local measured
  measured=$(python3 -c 'import json,sys; s=json.load(sys.stdin); print(":".join([
    "measured_I="+s["input_i"], "measured_TP="+s["input_tp"], "measured_LRA="+s["input_lra"],
    "measured_thresh="+s["input_thresh"], "offset="+s["target_offset"]]))' <<<"$stats")
  ffmpeg -v error -y -i "$input" -af "loudnorm=I=$loudness:TP=-2:LRA=11:linear=true:$measured" -ar 48000 "$output"
}

# The integrated loudness of a file, in LUFS.
loudness_of() {
  ffmpeg -hide_banner -i "$1" -af ebur128 -f null - 2>&1 | awk '$1 == "I:" { value = $2 } END { print value }'
}

# Whether nothing in a file is ever louder than -90 dB.
is_silent() {
  ffmpeg -hide_banner -i "$1" -af volumedetect -f null - 2>&1 |
    awk '/max_volume/ { found = 1; quiet = ($5 == "-inf" || $5 <= -90) } END { exit !(found && quiet) }'
}

# The gain for the music under a video's effects. A script whose score is the point of its video sets
# music_gain=0.5, the level every video used before 19 December 2026. Otherwise the music sits music_under dB
# (default 8) under the effects, so it stays in the background however busy they are.
music_gain_for() {
  local music=$1 effects=$2
  if [[ -n ${music_gain:-} ]]; then
    echo "$music_gain"
    return
  fi
  python3 -c 'import sys; m, e, under = map(float, sys.argv[1:]); print(10 ** ((e - under - m) / 20))' \
    "$(loudness_of "$music")" "$(loudness_of "$effects")" "${music_under:-8}"
}

# Whether a video has Benjie and Hazel as they used to look. See the comment at the top of this file.
uses_old_cats() {
  local script
  script=$(basename "$0")
  ${old_cats:-$([[ ${script:0:10} < 2026-12-29 ]] && echo true || echo false)}
}

# Says so when a video was made for Benjie's old body. See the warning at the top of this file.
warn_about_old_sprites() {
  local script
  script=$(basename "$0")
  if ${new_benjie:-$([[ ${script:0:10} > 2026-12-29 ]] && echo true || echo false)}; then
    return
  fi
  cat >&2 <<EOF
WARNING: $script was made before Benjie's new body, so its sprites may be wrong.
Do not use it for a new video without updating its sprites, positions and frame counts.
See "Older videos may have the wrong sprites" in the README.
EOF
}

# The ending of a video's files: none for the cursor video, -<video> for the others.
suffix_of() {
  [[ $1 == cursor ]] || echo "-$1"
}

# Writes the music and one video's sound effects, mixed and alone, at $loudness:
#   mix<suffix>-norm.wav, sfx<suffix>-norm.wav
#   parts/      each instrument and the video's sound effects on their own, each at $loudness
make_sound() {
  local video=$1 out=$2
  local suffix
  suffix=$(suffix_of "$video")
  mkdir -p "$out/parts"
  swiftc -O -D SOUND "$here/shared.swift" "$here"/20*.swift "$here"/sound/*.swift -o "$out/sound"
  "$out/sound" "$out" "$video"
  if ! ${music:-true}; then
    normalise "$out/sfx$suffix.wav" "$out/mix$suffix-norm.wav"
    return
  fi
  # A video with no effects has silent effects, so its music plays at full level.
  local gain=1
  if ${effects:-true}; then
    gain=$(music_gain_for "$out/music.wav" "$out/sfx$suffix.wav")
  fi
  ffmpeg -v error -y -i "$out/music.wav" -i "$out/sfx$suffix.wav" \
    -filter_complex "[0]volume=${gain}[m];[m][1]amix=inputs=2:normalize=0" "$out/mix$suffix.wav"
  normalise "$out/mix$suffix.wav" "$out/mix$suffix-norm.wav"
  for part in drums bass chords melody transitions; do
    # A score can leave a part out, as the silent film's piano has no drums, and silence cannot be normalised.
    if is_silent "$out/stems/$part.wav"; then
      rm -f "$out/parts/$part.wav"
      continue
    fi
    normalise "$out/stems/$part.wav" "$out/parts/$part.wav"
  done
  # Silence has no loudness to set, so a video with no effects gets no effects files.
  rm -f "$out/parts/effects.wav"
  if ${effects:-true}; then
    normalise "$out/sfx$suffix.wav" "$out/sfx$suffix-norm.wav"
    cp "$out/sfx$suffix-norm.wav" "$out/parts/effects.wav"
  fi
}

# Draws one video's picture and puts it together with its sound, as kitty-tiktok<suffix>.mp4 and
# kitty-tiktok<suffix>-no-music.mp4. Options as in the comment at the top of this file.
make_video() {
  local video=$1
  shift
  local sound_only=false opening=false
  if [[ ${1:-} == --sound ]]; then
    sound_only=true
    shift
  elif [[ ${1:-} == --opening ]]; then
    opening=true
    shift
  fi
  if [[ ${1:-} == -h || ${1:-} == --help ]]; then
    awk 'NR > 1 && !/^#/ { exit } NR > 1 { sub(/^# ?/, ""); print }' "$0"
    echo
    sed -n '4,31p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
    exit 0
  fi
  local screenshot=$here/desktop.webp
  if ! $sound_only; then
    warn_about_old_sprites
    if ! $opening; then
      screenshot=${1:-$screenshot}
      shift || true
    fi
  fi
  local out=${1:-$root/build/video}
  local fps=${FPS:-60}
  local suffix
  suffix=$(suffix_of "$video")
  mkdir -p "$out"

  local audio=true
  if $opening || { ! ${music:-true} && ! ${effects:-true}; }; then
    audio=false
  fi
  if $audio; then
    make_sound "$video" "$out"
  fi
  if $sound_only; then
    $audio || return 0
    echo "$out/mix$suffix-norm.wav"
    if ${music:-true}; then
      echo "$out/parts"
    fi
    return
  fi

  # A script whose video needs sprites the app does not have defines draw_sprites, which writes them to
  # the folder it is given. It runs inside this function, so this function's locals, such as screenshot and
  # out, hide the script's variables of the same names.
  if declare -F draw_sprites >/dev/null; then
    draw_sprites "$out/stages"
  fi
  # The app's own swing physics, for the dangle video.
  swiftc -O -D PICTURE "$here/shared.swift" "$here"/20*.swift "$here"/picture/*.swift \
    "$root/Kitty/Engine/Dangle.swift" "$root/Kitty/Engine/Clamped.swift" -o "$out/picture"
  local old=0
  if uses_old_cats; then
    old=1
  fi
  if $opening; then
    UNTIL=3 OLD_CATS=$old FPS=$fps "$out/picture" "$root" "$screenshot" "$video" "$out/stages" |
      ffmpeg -v error -y -f rawvideo -pix_fmt rgba -s 1080x1920 -r "$fps" -i - \
        -c:v libx264 -crf 18 -pix_fmt yuv420p -movflags +faststart "$out/opening$suffix.mp4"
    echo "$out/opening$suffix.mp4"
    return
  fi
  OLD_CATS=$old FPS=$fps "$out/picture" "$root" "$screenshot" "$video" "$out/stages" |
    ffmpeg -v error -y -f rawvideo -pix_fmt rgba -s 1080x1920 -r "$fps" -i - \
      -c:v libx264 -preset slow -crf 16 -profile:v high -pix_fmt yuv420p "$out/picture$suffix.mp4"
  if ! $audio; then
    ffmpeg -v error -y -i "$out/picture$suffix.mp4" -c:v copy -movflags +faststart "$out/kitty-tiktok$suffix.mp4"
    echo "$out/kitty-tiktok$suffix.mp4"
    return
  fi
  local versions=("kitty-tiktok$suffix:mix$suffix-norm")
  # With no music, the mix is the effects alone, so a -no-music copy would be the same file.
  if ${effects:-true} && ${music:-true}; then
    versions+=("kitty-tiktok$suffix-no-music:sfx$suffix-norm")
  fi
  for version in "${versions[@]}"; do
    local name=${version%%:*} audio=${version##*:}
    ffmpeg -v error -y -i "$out/picture$suffix.mp4" -i "$out/$audio.wav" -map 0:v -map 1:a \
      -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart "$out/$name.mp4"
    echo "$out/$name.mp4"
  done
  if ${music:-true}; then
    echo "$out/parts"
  fi
}
