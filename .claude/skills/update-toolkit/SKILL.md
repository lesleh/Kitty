---
name: update-toolkit
description: Keeps the video toolkit, the index and entries of reusable parts from the Critters videos, up to date. Use when a video is finished, when its shared or reusable code changes, or when the user asks whether the toolkit or list of reusable elements is current.
---

# Update the toolkit

The toolkit lists the reusable parts of the videos in `tools/video`. It has 2 levels, both in `.claude/skills/tiktok-videos`:

- `toolkit.md` is the index: one short line per part, grouped by the job the part does. Whoever plans a video reads all of it, so keep it short
- `toolkit/<topic>.md` holds the full entries, with their frame grabs beside them

This skill adds a video's parts to both and corrects what has gone out of date.

This changes only the docs. Do not move or rename a video's code while doing it. If a part should be shared, say so in its entry.

## 1. Find what is out of date

```bash
python3 .claude/skills/update-toolkit/check.py
```

It lists entries and index lines that do not match, the videos the toolkit never names, references to code that has moved or gone, and grabs that are missing or unused. It cannot tell whether a video that is named has every part listed, or whether a description is still true.

Update only the video the user is asking about, or the one just finished. Report the other videos with no entry, and ask before adding them: some were never posted, and may be left out on purpose. `strategy.md` says which are posted.

If the user only asked whether the toolkit is current, report what you found and stop.

## 2. Collect the video's parts

Read all the video's code, not only its main Swift file:

- `<date>-<video>.swift` and `<date>-<video>.sh`
- `stages/<video>.py`, for its sprites
- `sound/<video>.swift`, or its `Effects` extension, for its sounds
- anything it added to `picture/`, `sound/`, `shared.swift` or `lib.sh`, which `git log --stat -- tools/video` shows
- its plan, for the reasons behind its timing and what the user asked for

List a part if another video could use it: a camera move, transition, effect, prop, caption style, sprite trick, sound, or a way of timing a joke. Leave out what only makes sense in that one story.

## 3. Match each part to the toolkit

Read the index, then search the entries for the effect, not only the function's name. Then do one of these:

- **Same code, used again**: add the video and its times to 'Used in', and correct 'Status'
- **Same effect, new code**: add the new code to that entry's 'Where', and say how it differs
- **A new effect**: add an entry to the topic file for what it does on screen, and a line to the index
- **A sound**: add a row to the table in `sound.md`, or a line in its 'Music tricks'. These have no grab
- **A whole sequence that worked**: add a recipe to `recipes.md` that names its parts and gives its timing, and a line to the index

An entry has a `##` heading with its name, a sentence or 2 on what it looks like, its grab, and 4 lines:

- Where: the file, line and name
- Used in: which videos use it, and when, in seconds
- Status: shared, meaning it lives in `shared.swift`, `picture/*.swift`, `sound/*.swift` or `lib.sh`, or tied to the video that defines it
- To share: roughly what a move into shared code would need

In 'To share', name what the code really depends on: its cue enum, its stage's size, its sprites, or globals. Check by reading the code. Take times from the cue enum, not from memory.

If the video changes the ranking, update `sharing.md`: a part copied into one more video moves up, and a part that has been shared comes off.

### The index line

```
- **Name** (borrow): what it is good for. `file.md`
```

- Say what the part does for a story, not how it looks or works: "a sad little celebration, for an anticlimax", not "6 pixels that flop". Use the words someone planning a video would think of
- Put it once, under its main job. Add a new group only when no job fits
- **call** means a new video can use it as it is. Read the function before you write this: it must not read its own video's cues, places or sprites
- **borrow** means the code is there, but it needs its sprites drawn, or a copy with new times and places
- **copy** means a few lines or a pattern to follow

## 4. Grab the frames

Each new visual entry gets one grab, at the moment that shows the effect best.

Grabs are single frames at 270 by 480. Set `FRAME` (the frame number at 30 fps) on the picture binary that `lib.sh` builds:

```bash
FPS=30 FRAME=420 build/video/picture "$PWD" tools/video/desktop.webp glowup build/video/stages | ffmpeg -v error -y -f rawvideo -pix_fmt rgba -s 1080x1920 -i - -frames:v 1 -vf scale=270:480:flags=area -q:v 4 grab.jpg
```

Run the video's script once first, so the binary and the video's sprites exist. The made, waves and vfx videos also read the sound step's `music.wav` and `stems/` from the folder above the sprites. The morph and playfight videos need footage and a photo that are not in the repo, so their entries have no grab.

`FRAME` is the time multiplied by `FPS`.

- Save it as `toolkit/<effect>.jpg`, 270 by 480, in lower case with hyphens
- Build into the scratchpad if the binary in `build/video` is older than the code
- Do not render a whole video to get a grab
- Look at every grab. It must show what its caption says, at the time its caption gives. Pick another frame if it does not

## 5. Check it

Run `check.py` again. The update is done when it reports no problem you added, and you have looked at every new grab. `check.py --fix` corrects line numbers that have drifted, and leaves alone any name it cannot find exactly once.

Then tell the user which entries are new, which changed, and which videos still have none.
