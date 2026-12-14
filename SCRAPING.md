# Scraping the TikTok stats

A daily run reads every post's stats from TikTok Studio and appends them to 2 files in `data/`. The run is meant for a scheduled agent with a signed-in browser. It takes about one minute for 39 posts.

## The data files

Both files are append-only. A run adds rows to the end and never changes, sorts or removes a row already there.

### Reading the files for a report

A run can happen more than once on the same day, so a file can hold 2 rows for the same post and day. When you read the files for a report, the later row in the file wins:

- in `stats.csv`, keep the last row for each `captured_on` and `video_id`
- in `retention.csv`, keep the last row for each `captured_on`, `video_id` and `second`

Rows from different days are separate snapshots. Keep all of them.

### data/stats.csv

One row per post per run. All percentages are 0 to 100, not 0 to 1.

| Column | Type | Meaning |
|---|---|---|
| `captured_on` | date, `YYYY-MM-DD` | the day of the run, in the browser's local time zone |
| `video_id` | string of digits | TikTok's ID for the post. Treat it as text: it is too long for a 64-bit float |
| `title` | quoted text | the post's caption, with runs of whitespace replaced by one space. Empty for posts with no description. It can hold emoji |
| `posted_at` | ISO 8601 in UTC, such as `2026-12-04T10:57:05.000Z` | when the post went up |
| `views` | integer | total views |
| `likes` | integer | total likes |
| `comments` | integer | total comments |
| `shares` | integer | total shares |
| `avg_watch_s` | number of seconds, up to 2 decimals | average watch time |
| `pct_full` | percentage, one decimal | share of views that watched to the end |
| `pct_3s` | percentage, whole number | share of viewers still watching at 3 seconds. Empty when TikTok has no retention curve for the post |
| `src_foryou` | percentage, one decimal | views from the For You feed |
| `src_following` | percentage, one decimal | views from the Following feed |
| `src_profile` | percentage, one decimal | views from your profile page |
| `src_search` | percentage, one decimal | views from search |
| `src_other` | percentage, one decimal | every other source added together: TikTok's "Others" and "Sound", plus any source it adds later |

### data/retention.csv

The whole retention curve: one row per post per second per run. It joins to `stats.csv` on `captured_on` and `video_id`.

| Column | Type | Meaning |
|---|---|---|
| `captured_on` | date, `YYYY-MM-DD` | the day of the run, the same as in `stats.csv` |
| `video_id` | string of digits | TikTok's ID for the post |
| `second` | integer from 0 | seconds into the video |
| `pct_watching` | percentage, whole number | share of viewers still watching at that second. Second 0 is always 100 |

A post with no views, or with no curve from TikTok, has no rows here.

## Run it

You need the built-in browser pane, signed in to TikTok as the account owner. Claude in Chrome is not available in this organisation, so the run cannot use the user's Chrome session.

1. Open `https://www.tiktok.com/tiktokstudio/content` in the browser pane.
2. Check the page shows "Posts" with a number at the top left. If it shows a sign-in page instead, stop and ask the user to sign in in the pane. Do not enter the password yourself.
3. Show the browser pane, so the page runs as a foreground page.
4. Run the whole of `tools/stats/scrape.js` in the page with the JavaScript tool. It returns `'started'` at once.
5. Read `window.tiktokStats` until `done` is true. Wait inside the call with a loop of up to 40 one-second waits, as each call has a 45-second limit. Expect to read it once or twice.
6. Check the result. `error` must be missing, `count` must equal `expected`, and `skipped` must be empty. If any check fails, stop and report it: do not append part of a run.
7. Write `window.tiktokStats.stats` to a scratch file, with a final newline. Do the same for `window.tiktokStats.retention`.
8. Check each scratch file with `shasum -a 256`. Each hash must match the one in `window.tiktokStats.sha256`. A mismatch means the copy changed on the way, so get the text again.
9. Run `tools/stats/publish.sh <stats file> <retention file>`. It prints `merged <PR URL>` when it finishes.

`publish.sh` does the rest without asking:

- it makes a temporary worktree on a new branch, `stats/<date>-<time>`, from the latest `origin/main`
- it appends the rows there with `tools/stats/append.py`, which checks every row has the right number of columns
- it commits as `chore: add TikTok stats for <date>`, pushes, opens a PR to `main` and merges it
- it deletes the branch and the worktree

It never changes the checkout it runs from. To check a run without publishing it, add `--dry-run` before the file names: the script stops after the commit and prints it.

### The scheduled run

A daily scheduled task in the Claude desktop app runs these steps. The app must be open, and the computer awake, at the time it is due. If the app is closed, the run starts the next time the app opens.

## How the script gets each field

The script does not read numbers off the page. It reads each post's ID from the post list, then asks TikTok Studio's own data endpoint for that post. The page uses the same endpoint to draw its analytics.

### Finding the post IDs

The post list is on `https://www.tiktok.com/tiktokstudio/content`, under **Posts**. TikTok draws only the rows on screen, so the script scrolls the list from top to bottom and collects IDs as rows appear.

A post's caption links to `/@iamlesleh/video/<video_id>`. Posts with no description have no link, so the script reads each row's ID from the React properties behind the row instead.

### The data endpoint

For each post the script sends one request:

```text
GET /aweme/v2/data/insight/?aid=1988&locale=en-GB&tz_offset=0&type_requests=<JSON list>
```

The JSON list asks for 5 data types for the post's ID. Each type gives these fields:

| Data type | Fields in the response | Columns |
|---|---|---|
| `video_info` | `desc`, `create_time` (Unix seconds), `statistics.play_count`, `digg_count`, `comment_count`, `share_count` | `title`, `posted_at`, `views`, `likes`, `comments`, `shares` |
| `video_per_duration_realtime` | `value.value` | `avg_watch_s` |
| `video_finish_rate_realtime` | `value.value`, from 0 to 1 | `pct_full` |
| `video_retention_rate_realtime` | `value.list`, one `{timestamp, value}` per second, timestamp in milliseconds | `pct_3s` (timestamp 3000), all of `retention.csv` |
| `video_traffic_source_percent_realtime` | `value.value`, a list of `{key, value}` | the `src_` columns |

The endpoint works with the page's cookies alone. It does not need the signing parameters (`X-Bogus`, `msToken`) that the post list endpoint needs.

### Where the same numbers show in the Studio pages

You need this only to check a number by eye. Select **View analytics** on a post's row, or go to `https://www.tiktok.com/tiktokstudio/analytics/<video_id>`. The page has 3 tabs: **Overview**, **Viewers** and **Engagement**. Everything below is on **Overview**:

- views, likes, comments, shares and saves sit in a row of icons under the caption, in that order
- 'Video views', 'Average watch time' and 'Watched full video' are cards under that row
- 'Retention rate' is a chart drawn on a canvas, so the page text holds no numbers for it. Point at the chart to see a value
- 'Traffic source' lists the sources. The page says "Following", "Personal profile" and "Other". The endpoint says `Follow`, `Personal Profile` and `Others`

## Things to watch out for

- The data endpoint is internal and has no documentation. If TikTok changes it, `skipped` fills up or the columns go empty. Check a few numbers against the analytics page before you trust a run that looks odd.
- Posts with no views report 100% For You and zeros everywhere else. Ignore the traffic sources when `views` is 0.
- The analytics page says "Updated on" with the day before. The counts in the endpoint can be ahead of the page by a few hours.
- A hidden browser pane runs the page as a background page. Timers slow down, and the post list can stop drawing rows. If `count` is lower than `expected`, show the pane and run the script again.
- The header reads "Posts 0" while the page loads. The script waits for a number above 0, and stops with an error if none appears in 15 seconds.
- The post count includes private posts. They have rows like any other post, and most have no views.
- Do not edit, sort or deduplicate the data files by hand. Fix a bad run by appending a correct run for the same day. The later rows win when you read the files.
- Keep the half-second wait between requests in the script. It keeps the run from looking like a flood of requests.
