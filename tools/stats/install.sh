#!/usr/bin/env bash
# Sets this Mac to run daily.mjs every day at 09:17, with launchd. Run it again after changing daily.mjs.
#
#   tools/stats/install.sh            set it up, or update it
#   tools/stats/install.sh --remove   stop it. Leaves the browser profile, which holds the TikTok sign-in
#
# It installs a copy of daily.mjs, so the run does not depend on which branch is checked out here.
set -euo pipefail

label=com.leslie.kitty-stats
plist=$HOME/Library/LaunchAgents/$label.plist
support="$HOME/Library/Application Support/Kitty Stats"
log=$HOME/Library/Logs/kitty-stats.log
repo=$(cd "$(dirname "$0")/../.." && pwd)

launchctl bootout "gui/$UID/$label" 2>/dev/null || true
if [[ ${1:-} == --remove ]]; then
  rm -f "$plist"
  echo "removed $label"
  exit 0
fi

node=$(command -v node)
mkdir -p "$support" "$(dirname "$plist")"
chmod 700 "$support"
install -m 755 "$repo/tools/stats/daily.mjs" "$support/daily.mjs"

rm -f "$plist"
plutil -create xml1 "$plist"
plutil -insert Label -string "$label" "$plist"
plutil -insert ProgramArguments -array "$plist"
plutil -insert ProgramArguments.0 -string "$node" "$plist"
plutil -insert ProgramArguments.1 -string "$support/daily.mjs" "$plist"
plutil -insert EnvironmentVariables -dictionary "$plist"
plutil -insert EnvironmentVariables.KITTY_REPO -string "$repo" "$plist"
plutil -insert EnvironmentVariables.PATH -string "$(dirname "$node"):/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin" "$plist"
plutil -insert StartCalendarInterval -dictionary "$plist"
plutil -insert StartCalendarInterval.Hour -integer 9 "$plist"
plutil -insert StartCalendarInterval.Minute -integer 17 "$plist"
plutil -insert StandardOutPath -string "$log" "$plist"
plutil -insert StandardErrorPath -string "$log" "$plist"

launchctl bootstrap "gui/$UID" "$plist"
echo "$label runs daily at 09:17. Log: $log"
