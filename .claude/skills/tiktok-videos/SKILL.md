---
name: tiktok-videos
description: TikTok videos of the Critters cats made by tools/video. Use when planning a new video, changing a video or its music or sound effects, writing a post caption and tags, or reading the TikTok stats for a posted video.
---

# TikTok videos

Short vertical videos of the cats on a macOS Dock, drawn by the code in `tools/video`. The app is called Critters in every video. The repo and the app are still called Kitty.

The `dinner` video of 1 January 2027 is the model for new ones. The user said "that's the energy I want from my videos now". The `writers-room` skill says how it is written, and 'House rules' in [building.md](building.md) has what the user has had to repeat.

The order matters: an idea is tested before it is planned, and an opening before the rest is built. Each step costs far less than the one after it.

| Step | Read |
|---|---|
| 1. Update the stats | `SCRAPING.md`, [experiments.md](experiments.md) |
| 2. Choose and plan | [strategy.md](strategy.md), [characters.md](characters.md), the index in [toolkit.md](toolkit.md) |
| 3. Test the opening | below |
| 4. Build | [building.md](building.md), and [music.md](music.md) before changing any music or the sound steps in `lib.sh` |
| 5. Check and deliver | below |

[history.md](history.md) is the diary of every video. Search it for a video you remake or borrow from, and do not read it all.

For one job, read one file: strategy.md for a post caption, `SCRAPING.md` for the stats.

## Words to use

| Term | What it is |
|---|---|
| **Post caption** | The text on the TikTok post, with the tags. Changing it needs no render. When the user says "caption", they mean this |
| **On-screen line** | Words drawn in the video. Changing one means rendering again. Say when it appears, such as "the on-screen line at 8 seconds". The code calls these captions |
| **Hook** | The first on-screen line, up from frame 0 |

## 1. Update the stats

Follow 'Update the Buffer stats' in `SCRAPING.md`. Write down the result of any experiment that has been up for 3 days.

## 2. Choose and plan

To come up with an idea, or to develop one, use the `writers-room` skill first. These steps start from an idea the user has chosen.

1. Put the idea through the 3 tests in [strategy.md](strategy.md). If it fails the send test, say so and offer the nearest version that passes. The user can make it anyway: these are for fun.
2. Give the video its own format. The user rejects one that reads as a clone of an earlier video.
3. Write the plan to `.ai-plans/<video>.md`:
   - the idea in 2 sentences, its answers to the 3 tests, and the experiment it is part of, if any
   - its gags: for each, what we see, what we expect, and how that is broken. If the user brings only a premise, work these out first, as the `writers-room` skill says
   - a table with the time, the picture, the on-screen line and the sound for each beat
   - 3 openings, each a different picture and line, not 3 wordings of one
   - the toolkit parts it reuses, and what has to be made new
4. Plan the shots, light and sound with the `cinematic-videos` skill. Its slow moves and unexplained mystery shots stay out of the first 3 seconds.
5. Show the plan, and wait for the user to approve it before you build anything. They often replace the hook. Show the on-screen lines as a list of their own, as they are in the user's voice.

The plan is done when it answers the 3 tests, has 3 openings and a beat for every second, lands a complete joke by 8 seconds, and tops it at the end.

## 3. Test the opening

Do this before you build the rest. It costs about a minute for each opening, against hours for a whole video.

1. Build only the first 3 seconds of each opening in the video's file.
2. Make each one with `tools/video/<date>-<video>.sh --opening`, and rename the file between openings. It is silent.
3. Put them on one sheet with `tools/video/opening.sh <sheet.png> <opening>...`, next to the opening of a video that held viewers, such as `knock`.
4. Give the sheet to an agent that has not seen the conversation. Give it only the picture, with the rows numbered and not named. Say it is scrolling TikTok and each row is one video. For each row, ask what is going on, what it expects to happen next, and which row it would stop on.
5. An opening fails if the agent cannot say what is going on, or expects nothing. Fix it or drop it.
6. Show the user the sheet, say what the agent said, and recommend one. The user chooses. If 2 are good, offer both as a pair for experiment 1.

An agent can say if an opening is clear. It cannot say if it is funny, or how many people will stay.

## 4. Build

Read [building.md](building.md) first. Build only what the approved plan and the chosen opening need.

A mock-up the user asks to "just see" goes in the session scratchpad, not the repo.

**Never base new work on a video dated up to 29 December 2026 without updating its sprites.** Both cats were redrawn. building.md says how.

## 5. Check and deliver

You cannot hear the audio or watch the video. Measure it and look at frames, then tell the user what only listening can confirm.

1. Render only this video. Never render the others to compare: the user counts it as wasted time. If a shared change could alter them, say so and ask.
2. Make a contact sheet with `tools/video/sheet.sh build/video/kitty-tiktok-<video>.mp4` and look at every frame. No line may cover the cat. Lines, his face and the payoff stay inside the yellow outline, and nothing that matters is under the red. Then search the video's Swift file for every place a line is given its own `top`: none may be under 260, as the search bar covers what is above it.
3. Look at the opening again with `tools/video/opening.sh`. It must still match the one the user chose.
4. If it loops, make a sheet of the last 8 frames and the first 4. Nothing may jump.
5. Measure the loudness with `ffmpeg -i <video> -af ebur128=peak=true -f null -`. It must be about -18 LUFS, with the peak under 0 dBFS.
6. Lint with `xcrun swift-format lint --strict --recursive tools/video`. If the change touched the app or `tools/art`, run `./scripts/check.sh` too.

Then:

- Copy the video and its `-no-music` copy to `~/Desktop`. Never replace a file the user has posted: give the new one a new name. If the sound changed, refresh `~/Desktop/kitty-tiktok-parts` from `build/video/parts`.
- Add its row to [history.md](history.md), and its line to [experiments.md](experiments.md) if it is part of one.
- Add its reusable parts with the `update-toolkit` skill.
- Commit the change, and tell the user which files on the Desktop are new.
