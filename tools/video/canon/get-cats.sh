#!/usr/bin/env bash
# Downloads stand-in meows for canon.py into a folder: tenor.wav, lead.wav, bari.wav and bass.wav.
#
#     tools/video/canon/get-cats.sh <folder>
#
# The kitten, "Meow" and "Cat" come from Scratch 1.4 (MIT Media Lab, CC BY-SA 3.0, which asks for credit and for the
# same licence on anything made from them). The lead comes from Google's AudioSet samples, whose terms are not
# confirmed. Keep the files out of the repo. To use other cats, record one clean meow each and give them these names.
set -euo pipefail
out=${1:?usage: get-cats.sh <folder>}
mkdir -p "$out"
out=$(cd "$out" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
curl -fsSL -o scratch.deb 'http://archive.ubuntu.com/ubuntu/pool/universe/s/scratch/scratch_1.4.0.6~dfsg1-6.1_all.deb'
curl -fsSL -o lead.wav https://storage.googleapis.com/audioset/miaow_16k.wav
ar x scratch.deb
tar -xf data.tar.*
animals=usr/share/scratch/Media/Sounds/Animal
wav() { ffmpeg -v error -y "${@:3}" -i "$1" -ac 1 -ar 44100 -c:a pcm_s16le "$out/$2.wav"; }
wav "$animals/Kitten.wav" tenor -t 0.8
wav lead.wav lead -ss 0.74 -t 1.21
wav "$animals/Meow.wav" bari -t 0.58
wav "$animals/Cat.mp3" bass
