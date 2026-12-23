---
name: cinematic-videos
description: Film theory and visual comedy for the Critters videos made by tools/video, with a citation for every rule. Use when a video should be funny or feel cinematic, when cats or the cursor interact, or when planning shots, camera moves, cuts, slow motion, light, colour grades, sound design or a genre parody.
---

# Cinematic videos

What film-makers know about shots, cuts, light and sound, applied to the code-rendered videos in `tools/video`. The `tiktok-videos` skill says what has worked on TikTok and how to build and check a video. This skill says how to make each shot and cut carry feeling.

Where this skill and the `tiktok-videos` skill's strategy.md disagree, strategy.md wins. It records the user's own results and taste. Film theory is general advice.

## Citations

Every rule carries a citation key in square brackets, such as `[murch-blink, 'The Rule of Six', from p. 17]`. [sources.md](sources.md) lists every key with the full reference and how much of the source was read. 2 other markers appear:

- `[inference]`: our own application of a cited idea to this renderer or format
- `[uncited]`: common practice with no source found

Lines that start "In the renderer" map a rule onto the code, and are always inference.

When you tell the user why a shot, cut or grade is built a certain way, name the key, so they can trace the idea. Keep the inference and uncited markers when you pass a rule on. When you add a rule to this skill, add its source to sources.md, or mark it.

## Reference

Read the file the work needs:

- [camera.md](camera.md): shot sizes, angles, camera moves, lens and focus, composition, and the vertical frame
- [editing.md](editing.md): where to cut, Murch's rule of six, transitions, pace, cutting to music, slow motion, suspense
- [light-colour-sound.md](light-colour-sound.md): contrast and affinity, light, colour scripts, grading, how sound changes the picture, the mix
- [story-and-genre.md](story-and-genre.md): staging a 32-pixel cat, comic timing, story in 20 to 70 seconds, genre conventions to parody
- [comedy.md](comedy.md): silent comedy, what each cat and the cursor wants, cats together, and what to take from Edgar Wright, Buster Keaton and others

## Plan a cinematic video

Do these steps inside the `tiktok-videos` skill's planning step. They add to its plan, not replace it.

1. Name the feeling the viewer should have at the drop, in a few words. Emotion comes first in every choice that follows [murch-blink, from p. 17].
2. Draw an intensity line across the beats: setup, build, peak, payoff. Hold affinity early so the peak has contrast to spend [block-review]. Read [light-colour-sound.md](light-colour-sound.md).
3. Write a colour script: one grade for each beat, each change with a visible cause [eggleston-moma] [studiobinder-lighting].
4. Add these columns to the plan's timeline table: the shot size, the camera move, the cut into the shot, and the question the shot answers [mackendrick]. Read [camera.md](camera.md) and [editing.md](editing.md).
5. If the video has a joke, say what each character wants and why they cannot all have it, and who tells the joke: the edit or the action. Read [comedy.md](comedy.md).
6. For a genre parody, list the conventions you will use from [story-and-genre.md](story-and-genre.md).

The plan is done when every shot has a size, a move and a reason, every cut changes the framing a lot or is a continuous move, every grade change has a cause on screen, and every impact has a sound.

## Check a cinematic render

Use these with the checks in the `tiktok-videos` skill:

- the contact sheet shows the most contrast at the drop, not before it [block-review]
- no cut is to a slightly closer version of the same framing [murch-blink, 'Why Do Cuts Work?', from p. 5]
- the point of interest stays in about the same part of the screen across each cut, unless the cut means to jolt [murch-blink, from p. 17] [mascelli]
- screen direction holds across each cut, or reverses on purpose [wiki-180]
- the story still reads in the frames with no sound, as Murch cuts his first assembly silent [murch-blink, Afterword]
- the joke passes 'Check the joke' in [comedy.md](comedy.md)
- every move starts and ends on a still frame, except a whip [mascelli]
