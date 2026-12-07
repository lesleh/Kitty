#!/bin/sh
# Films a scripted take of the real app: builds a debug Kitty, quits any running one, puts the cat on the Dock
# above the Trash, waits, then plays the take. The take moves the cursor, so keep your hands off the mouse until
# it ends.
#
#   scripts/film.sh [seconds]
#
# The cat sits still on the Dock for the wait, 20 seconds unless you give another, so you can switch to a clean
# desktop and line the phone up on it. Start recording at the tink and stop at the pop, about 4.5 seconds later.
# The pop lines the footage up with the log. Keep off the mouse until the chime, when the take is over.
#
# The cat starts at the Dock's right end, by the Trash, so it starts in the same place however many apps are
# open. Each take leaves its log in build/film, for the video tools.
set -e
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

xcodebuild -project Kitty.xcodeproj -scheme Kitty -configuration Debug -derivedDataPath build \
    CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= build -quiet
pkill -x Kitty || true

mkdir -p build/film
stamp=$(date +%Y-%m-%dT%H-%M-%S)
wait_for=${1:-20}
build/Build/Products/Debug/Kitty.app/Contents/MacOS/Kitty -film YES -filmLeadIn "$wait_for" &
kitty=$!
echo "The cat is on the Dock. The take starts in $wait_for seconds and lasts about 20."
echo "Switch desktops. Record from the tink to the pop, and keep off the mouse until the chime."
while [ "$wait_for" -gt 0 ]; do
    if [ $((wait_for % 5)) -eq 0 ] || [ "$wait_for" -le 3 ]; then echo "$wait_for"; fi
    sleep 1
    wait_for=$((wait_for - 1))
done
wait $kitty
afplay /System/Library/Sounds/Glass.aiff &

logs="$HOME/Library/Containers/uk.co.lesleh.Kitty/Data/Documents"
latest=$(ls -t "$logs"/film-*.jsonl | head -1)
cp "$latest" "build/film/film-$stamp.jsonl"
echo "Take saved: build/film/film-$stamp.jsonl"
