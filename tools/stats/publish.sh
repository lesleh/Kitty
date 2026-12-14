#!/usr/bin/env bash
# Append a run's rows on a new branch from origin/main, then push, open a PR and merge it.
# Usage: publish.sh [--dry-run] <new-stats.csv> <new-retention.csv>
# --dry-run stops after the commit and prints it, with nothing pushed.
set -euo pipefail

dry_run=false
if [[ ${1:-} == --dry-run ]]; then
  dry_run=true
  shift
fi
if [[ $# -ne 2 ]]; then
  echo "usage: $0 [--dry-run] <new-stats.csv> <new-retention.csv>" >&2
  exit 2
fi
stats=$(realpath "$1")
retention=$(realpath "$2")

day=$(head -1 "$stats" | cut -d, -f1)
if [[ ! $day =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
  echo "first row of $stats does not start with a captured_on date: $day" >&2
  exit 1
fi

repo=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
branch="stats/$day-$(date +%H%M%S)"
work=$(mktemp -d)
dir="$work/stats"

cleanup() {
  git -C "$repo" worktree remove --force "$dir" 2>/dev/null || true
  git -C "$repo" branch -D "$branch" >/dev/null 2>&1 || true
  rm -rf "$work"
}
trap cleanup EXIT

git -C "$repo" fetch -q origin main
git -C "$repo" worktree add -q -b "$branch" "$dir" origin/main
python3 "$dir/tools/stats/append.py" "$stats" "$retention"
git -C "$dir" add data/stats.csv data/retention.csv
git -C "$dir" commit -q -m "chore: add TikTok stats for $day" \
  -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"

if $dry_run; then
  git -C "$dir" log -1 --stat --format='%s%n%n%b'
  exit 0
fi

git -C "$dir" push -q -u origin "$branch"
url=$(cd "$dir" && gh pr create --base main --head "$branch" \
  --title "chore: add TikTok stats for $day" \
  --body "Daily TikTok stats from the scheduled run on $day. See SCRAPING.md.

🤖 Generated with [Claude Code](https://claude.com/claude-code)")
(cd "$dir" && gh pr merge "$url" --merge)
git -C "$repo" push -q origin --delete "$branch" || true
echo "merged $url"
