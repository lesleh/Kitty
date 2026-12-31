---
name: tiktok-videos
description: TikTok videos of the Critters cats made by tools/video. Use when planning a new video, changing a video or its music or sound effects, writing a post caption and tags, or reading the TikTok stats for a posted video.
---

# TikTok videos

The videos are vertical clips, most of them 12 to 20 seconds long, of the cats on a macOS Dock, rendered by `tools/video`. The README section 'Making the TikTok videos' lists the videos, the files and the commands. This skill holds what the code does not: what has worked on TikTok, the user's preferences, and the checks a render must pass.

The app is called Critters in every video. The repo and the app are still called Kitty.

Read these when the work needs them:

- [strategy.md](strategy.md): what the stats showed, the 3 tests every video passes, post captions and tags, posting rules, and ideas not yet made. Read it before planning a video, writing a post caption or reading stats.
- [experiments.md](experiments.md): what is being tested now, and what past tests settled. Read it before planning a video and when reading stats.
- [history.md](history.md): the diary of every video, with what the user asked for and turned down. Read only the entry for a video you remake or borrow from.
- [characters.md](characters.md): who Benjie and Hazel are, how each one thinks, moves and reacts, and how they play off each other. Read it before planning a video with either cat in it.
- [toolkit.md](toolkit.md): the index of every part of the videos worth using again, grouped by the job it does, such as building tension or getting a laugh. Read all of it before you plan or build a video, so the new one reuses what exists. Each line names the file in `toolkit/` with the full entry: open only the ones for the parts you choose.
- [music.md](music.md): how the shared theme is built, the limits any change must keep, and the sound bugs already fixed. Read it before changing anything in `sound/main.swift` or the sound steps in `lib.sh`.

## Words to use

A video has text in 2 places, and "caption" alone could mean either. Use these terms with the user, in plans and in these files:

| Term | What it is |
|---|---|
| **Post caption** | The text on the TikTok post, under the username, with the tags. It is not in the video file, so changing it needs no render |
| **On-screen line** | Words drawn in the video itself. Each has a time, and changing one means rendering again |
| **Hook** | The first on-screen line, up from frame 0 |

- When the user says "caption" and nothing else, they mean the post caption, as TikTok does. The user meant that on the duel video, and the line went into the video by mistake.
- When you talk about an on-screen line, say when it appears, such as "the on-screen line at 8 seconds".
- In the code, `captions`, `PixelCaptions` and the pixel, title and impact captions named after them are all on-screen lines. Keep those names in code, and say "on-screen line" to the user.

## Plan a new video

To come up with an idea, or to develop or test one, use the `writers-room` skill first. These steps start from an idea the user has chosen.

1. Update the Buffer stats, as `SCRAPING.md` says, and fill in any result in [experiments.md](experiments.md) that is at least 3 days old. Then read [strategy.md](strategy.md), [characters.md](characters.md), and all of the index in [toolkit.md](toolkit.md). Then read the full entries for the parts the idea could use.
2. Put the idea through the 3 tests in [strategy.md](strategy.md), and write the answers at the top of the plan. If it fails the send test, say so and offer the nearest version that passes. The user can build it anyway: these are for fun.
3. Say which experiment in [experiments.md](experiments.md) this video is part of, if any. The user can decline.
4. Give the video its own format. A known story with a new cat in it reads as a clone of the first video, and the user rejected one for that reason.
5. Write the plan to `.ai-plans/<video>.md`: the idea in 2 sentences, then a timeline table with the time, the picture and the on-screen line for each beat. Under the table, list the toolkit parts it reuses and the beat each is for, and what has to be made new. If it reuses none, say why none fit.
6. Plan the shots, cuts, light and sound with the `cinematic-videos` skill. Its slow moves and unexplained mystery shots stay out of the first 3 seconds.
7. Write 3 openings for the same story, each a different picture and line, not 3 wordings of one.
8. Show the plan and wait for the user to approve it before you build. The user often replaces the hook, so keep the rest easy to change.

The plan is done when it answers the 3 tests, has 3 openings, has a beat for every second, lands a complete joke by 8 seconds and tops it at the end.

## Test the opening

Do this before you build the rest. It costs about a minute for each opening, against hours for a whole video.

1. Build only the first 3 seconds of each opening in the video's file.
2. Make each one with `tools/video/<date>-<video>.sh --opening`, and rename the file between openings. It is silent.
3. Put them on one sheet with `tools/video/opening.sh <sheet.png> <opening>...`, next to the opening of a video that held viewers, such as `knock`.
4. Give the sheet to an agent that has not seen the conversation. Give it only the picture, with the rows numbered and not named. Say it is scrolling TikTok and each row is one video. For each row, ask what is going on, what it expects to happen next, and which row it would stop on.
5. An opening fails if the agent cannot say what is going on, or expects nothing. Fix it or drop it.
6. Show the user the sheet, say what the agent said, and recommend one. The user chooses. If 2 are good, offer both as a pair for experiment 1.

An agent can say if an opening is clear. It cannot say if it is funny, or how many people will stay.

## Build it

A new video adds 2 files, named for the day it is made as `YYYY-MM-DD`, and touches one more. Follow how the `mouse` video does it:

- `<date>-<video>.swift`: the whole video. At the top, a type that conforms to `Video` and points at the rest, then a cue enum with every moment the picture and sound share. Under `#if PICTURE`, its scenes, a `<video>Scene(_:)` that picks between them, and its on-screen lines. Under `#if SOUND`, an `Effects` extension with a `<video>()` method that adds its sound effects
- `shared.swift`: the video's type in `videos`
- `<date>-<video>.sh`: a new script that makes only this video, named for the day it is made as `YYYY-MM-DD`, such as `2026-12-02-yarn.sh`. Copy another video's script: it sources `lib.sh` and calls `make_video <video>`. A video that needs sprites of its own defines `draw_sprites`, as `2026-12-02-sphynx.sh` does

A scene returns a `Shot`: the main cat, the cursor and the camera, plus a list of layers. Add dust, confetti and other shared extras with `shot.add(_:)`, and the video's own drawing with `shot.draw(_:_:)` at a `Depth`. A video can define its own layer types in its file, as the yarn video does with `YarnBall`.

Code every video shares goes in `shared.swift`, `sound/main.swift` or the file in `picture/` for its topic, and steps every video shares go in `lib.sh`, not in a video's files. In `picture/`, movement and timing go in `motion.swift`, layers any video can add in `layers.swift`, the cat in `cat.swift`, the `Shot` and `Camera` in `shot.swift`, rain in `rain.swift`, the worn sepia look in `old-film.swift`, macOS windows, dialogs and system text in `mac.swift`, and drawing a whole frame in `frame.swift`. `main.swift` holds only the arguments and the loop that writes the frames. Change an older video's file only when the user asks for a change to that video. When a new video needs a part the toolkit marks **borrow** or **copy**, write a shared version first, with its times and places passed in, and use that. Leave the original where it is, compare a frame of each to check they match, and mark the part **call** with the `update-toolkit` skill. Render only the video you are working on.

Use the helpers in `picture/motion.swift` before writing movement maths by hand. `thrown` moves anything along an arc, `wobble` and `bounce` give shakes and bounces that die away, and `keyframes` moves a value through timed keys. `punch`, `shake` and `flash` mark a hit. Something that goes through several moves in turn, such as riding a tree, flying off it, sitting and flying back, is a `Timeline`: each step starts from where the last one left off, as the timber video's ginger, baubles and star do.

Put every cue on the beat grid: 120 bpm, so a beat every 0.5 seconds and a bar every 2 seconds. Use `Music.breakdown` (13 seconds) for the hush before the payoff and `Music.drop` (14 seconds) for the payoff itself.

On-screen lines use 2 marks. `*word*` draws the word in the highlight colour. A line that starts with `~` is drawn smaller, under the main line.

New videos use the pixel captions in `picture/captions.swift` by default. The user made them the default on 4 December 2026, after the yarn, install, mouse and panic videos. Leave the older videos' white boxes as they are. To opt a video in, give its `Video` type a `pixelCaptions`, with its hits and any impact captions. The pixel font has only the characters in `pixelGlyphs`, so add a glyph when an on-screen line needs a new one. An on-screen line that changes within a second of the last one can hide its highlight, which lands a beat after its line: mark it as an impact, so the highlight lands with it.

New videos use the title look, which is `PixelCaptions`' default. The user chose it on 19 December 2026 because the boxes looked dull, and made it the default the same day. The older videos pass `style: .box`, so they keep the boxes. It drops the box, draws the plain words small and the highlighted words big in pixel bands of the highlight colour, and uses the bold font in `titleGlyphs` in `picture/title-captions.swift`. Put the punchline word between `*` marks, as it becomes the big word. A character with no bold glyph falls back to its thin regular glyph, so draw a bold one when an on-screen line needs it. Leave older videos on the boxes.

Sprites only a video needs come from a Python script that writes them into the build folder, as `stages/main.py` does. Keep them out of `Kitty/Assets.xcassets`, so the app does not change.

### Older videos have the wrong sprites

**Do not base a new video, or a new part, on a video dated up to 29 December 2026 without updating its sprites.** Hazel was redrawn on 28 December and Benjie got his new body on 29 December, so the older videos' sprites, positions and frame counts are wrong for them. That covers copied scenes, `stages/` scripts and anything borrowed from the toolkit. The README section 'Older videos may have the wrong sprites' says what goes wrong.

A new video gets the app's cats. When you borrow from an older one:

- **Sprites:** start from `cat/benjie.py`, `cat/benjie_side.py` or `cat/hazel.py` in `tools/art`, not from `sitting.py`, `old-cats/` or an older stage script. More faces for both are in `tools/video/faces`.
- **Walks and runs:** count frames with `coat.layout.walkFrames` and `runFrames`, not `% 4` and `% 2`. Benjie has 8 and 6. The app shows each walk frame for 0.125 seconds and each run frame for 0.055.
- **Places on the cat:** Benjie's frames are 56 by 42 pixels and Hazel's 48 by 36, so work out the face, head and paws again. `catX` is still the left edge of a 32-pixel frame around either, so they stand where any other cat would.
- **Eyes:** Benjie's `dangle` and `fall` frames have eyes in them. Pass `coat: .calico` to `eyes(lookingAt:)` for Hazel, as her eyes are higher.
- **Check:** grab a frame of every borrowed pose and look at it before building on it.

An older script prints a warning when it renders. A new script dated 29 December 2026 sets `new_benjie=true`, and any later one needs nothing.

Mock-ups the user asks to "just see", such as a possible new coat, go in the session scratchpad. Keep them out of the repo unless the user asks for them to be made real.

### The screenshot

The desktop behind every video is `tools/video/desktop.webp`, and every video's script uses it when you give no path. The Dock positions in `picture/settings.swift`, and the icon positions in `InstallDock` in the install video's file, are measured from it, so a different screenshot means measuring the Dock again. The MIT licence does not cover it, because the wallpaper and Dock icons are Apple's.

## Check the render

You cannot hear the audio or watch the video. Check by measuring and by looking at frames, then tell the user what only listening can confirm.

1. Render only the video you are working on, even after a change to shared code. Do not render the other videos to compare them: they are already posted, and the user counts it as wasted time. Building any video compiles every video's file, so a change that breaks another still fails the build. If a shared change can alter what other videos draw or play, such as a change to the music, say so and ask before rendering them.
2. Make a contact sheet of the new video with `tools/video/sheet.sh build/video/kitty-tiktok-<video>.mp4`. It shows a frame every third of a second, 6 to a row, so each row is one bar. It shades the areas TikTok's buttons and text cover, as the 'Safe areas' section in [strategy.md](strategy.md) describes. Look at every frame. No on-screen line may cover the cat, a heart or an icon. On-screen lines, the cat's face and the payoff must stay inside the yellow outline. In the opening the Dock must show above TikTok's username and post caption, which the `opening` camera in `picture/shot.swift` does.
3. Make a sheet of the last 8 frames and the first 4 frames. The loop must flow straight through, with nothing jumping.
4. Measure the loudness with `ffmpeg -i <video> -af ebur128=peak=true -f null -`. The integrated loudness must be about -18 LUFS, the `loudness` in `lib.sh`, and the peak must stay under 0 dBFS.
5. Lint the scripts: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun swift-format lint --strict --recursive tools/video`. `./scripts/check.sh` does not cover `tools/video`.
6. If the change touched the app or `tools/art`, run `./scripts/check.sh` as well.

The render is done when every step passes and you have looked at every frame of the sheets.

## Deliver it

- Add the video's row to the table in [history.md](history.md), and its line in [experiments.md](experiments.md) if it is part of one.
- Copy the video and its `-no-music` copy to `~/Desktop`.
- A video the user has posted must stay on the Desktop as it is. Give the new one a new name, such as `kitty-tiktok-v3.mp4`, or rename the old one to `-v1` first.
- When the sound changed, refresh `~/Desktop/kitty-tiktok-parts` from `build/video/parts`.
- Add the video's reusable parts to the toolkit with the `update-toolkit` skill.
- Commit the change and tell the user which files on the Desktop are new.
