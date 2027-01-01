# Building a video

The code rules for `tools/video`. Read this once the plan is approved and before writing any Swift. [SKILL.md](SKILL.md) has the steps before and after.

## House rules

The user has corrected each of these. Check them before the first render. They apply to new videos, even where the toolkit still lists a part that breaks one.

- **The cursor** is the real vector Mac cursor, `drawCursor` in `picture/layers.swift`, never pixel art. It is the only human in the picture: never draw a hand.
- **Words** go in on-screen lines, never in speech bubbles.
- **No words above 260px.** TikTok's search bar covers them. Check every `top` in `places`. If the cat is in the way, move him or make him smaller, not the words.
- **Music** comes from the Critters theme, from `Score` in `shared.swift`. Use `lonelyMelody` for sad. Change its key, speed or instruments, and do not write a new tune. A video cut to a TikTok sound has no music of its own.
- **Sad** is done with his face. No teardrop.
- **Faces** turn to the viewer for an expression. The user found side-on ones poor.
- **Footsteps** are quiet. Loud, repeated ones annoyed the user's daughter.
- **He does not know what is coming.** He never checks for a fall before he falls.

## The files

A new video adds 2 files, named for the day it is made as `YYYY-MM-DD`, and touches one more. Follow how the `mouse` video does it.

| File | What goes in it |
|---|---|
| `<date>-<video>.swift` | The whole video: a type that conforms to `Video`, then a cue enum with every moment the picture and sound share. Under `#if PICTURE`, its scenes, a `<video>Scene(_:)` that picks between them, and its on-screen lines. Under `#if SOUND`, an `Effects` extension that adds its sound effects |
| `<date>-<video>.sh` | Sources `lib.sh` and calls `make_video <video>`. Copy another video's. It defines `draw_sprites` if the video needs sprites of its own, as `2026-12-02-sphynx.sh` does |
| `shared.swift` | The video's type, added to `videos` |

A scene returns a `Shot`: the main cat, the cursor, the camera and a list of layers. Add shared extras such as dust with `shot.add(_:)`, and the video's own drawing with `shot.draw(_:_:)` at a `Depth`.

Sprites only a video needs come from a Python script that writes them into the build folder, as `stages/main.py` does. Keep them out of `Kitty/Assets.xcassets`, so the app does not change.

## Where shared code goes

| Code | File |
|---|---|
| Movement and timing | `picture/motion.swift` |
| Layers any video can add | `picture/layers.swift` |
| The cat | `picture/cat.swift` |
| `Shot` and `Camera` | `picture/shot.swift` |
| Rain, and the worn sepia look | `picture/rain.swift`, `picture/old-film.swift` |
| macOS windows, dialogs and system text | `picture/mac.swift` |
| Drawing a whole frame | `picture/frame.swift` |
| Sound | `sound/main.swift` |
| Steps every video's script shares | `lib.sh` |

- Change an older video's file only when the user asks for a change to that video.
- When you need a part the toolkit marks **borrow** or **copy**, write a shared version first, with its times and places passed in. Leave the original where it is, compare a frame of each, and mark the part **call** with the `update-toolkit` skill.

## Movement and timing

- Use the helpers in `picture/motion.swift` before writing movement maths by hand: `thrown` for arcs, `wobble` and `bounce` for shakes that die away, `keyframes` for a value through timed keys, and `punch`, `shake` and `flash` for a hit.
- Use a `Timeline` for something that goes through several moves in turn. Each step starts where the last one ended, as in the timber video.
- In the opening, show the Dock above TikTok's username and post caption. The `opening` camera in `picture/shot.swift` does.
- Put every cue on the beat grid: 120 bpm, so a beat every 0.5 seconds and a bar every 2. In the full theme, bar 5 starts at 8 seconds, `Music.breakdown` is the hush at 13 and `Music.drop` is at 14. The first joke lands by 8 seconds, so the drop is for the one that tops it.

## On-screen lines

- `*word*` draws the word big, in the highlight colour. Put the punchline between the marks. A line that starts with `~` is drawn smaller, under the main line.
- New videos use the title look, the default of `PixelCaptions`. Give the `Video` type a `pixelCaptions`, with its hits and any impact captions. Older videos pass `style: .box` or use white boxes: leave them.
- The fonts have only the characters in `pixelGlyphs` and the bold `titleGlyphs`. Draw any that a line needs. A character with no bold glyph falls back to the thin one.
- A line that changes within a second of the last one can hide its highlight, which lands a beat later. Mark it as an impact, so they land together.

## Older videos have the wrong sprites

**Do not base a new video, or a new part, on a video dated up to 29 December 2026 without updating its sprites.** Hazel was redrawn on 28 December, Benjie got his new body on 29 December, and Hazel got hers on 1 January 2027, so the older videos' sprites, positions and frame counts are wrong for them. That covers copied scenes, `stages/` scripts and anything borrowed from the toolkit. The README section 'Older videos may have the wrong sprites' says what goes wrong.

A new video gets the app's cats. When you borrow from an older one:

- **Sprites:** start from `cat/benjie.py`, `cat/benjie_side.py`, `cat/hazel.py` or `cat/hazel_side.py` in `tools/art`, not from `sitting.py`, `old-cats/` or an older stage script. More faces for both are in `tools/video/faces`.
- **Walks and runs:** count frames with `coat.layout.walkFrames` and `runFrames`, not `% 4` and `% 2`. Benjie has 8 and 6. The app shows each walk frame for 0.125 seconds and each run frame for 0.055.
- **Places on the cat:** Benjie's frames are 56 by 42 pixels and Hazel's 60 by 46, so work out the face, head and paws again. `catX` is still the left edge of a 32-pixel frame around either, so they stand where any other cat would.
- **Eyes:** Both cats' `dangle` and `fall` frames have eyes in them. Pass `coat: .calico` to `eyes(lookingAt:)` for Hazel, as her eyes are higher.
- **Check:** grab a frame of every borrowed pose and look at it before building on it.

An older script prints a warning when it renders. A new script dated 29 December 2026 sets `new_benjie=true`, and any later one needs nothing.

Mock-ups the user asks to "just see", such as a possible new coat, go in the session scratchpad. Keep them out of the repo unless the user asks for them to be made real.

## The screenshot

The desktop behind every video is `tools/video/desktop.webp`, and every video's script uses it when you give no path. The Dock positions in `picture/settings.swift`, and the icon positions in `InstallDock` in the install video's file, are measured from it, so a different screenshot means measuring the Dock again. The MIT licence does not cover it, because the wallpaper and Dock icons are Apple's.
