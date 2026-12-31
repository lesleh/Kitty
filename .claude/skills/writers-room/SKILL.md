---
name: writers-room
description: A writers' room that comes up with ideas for the Critters cat videos and develops them with the user, then has separate agents criticise the result. Use when the user wants to brainstorm, pitch, punch up or stress-test a video idea, or asks for the writers' room. Planning and building the chosen video is the tiktok-videos skill's job.
---

# Writers' room

Takes a video from nothing to an idea the user has agreed, with its beats worked out and checked. The `tiktok-videos` skill then plans and builds it.

One agent, you, plays the whole room, because the joke, the framing and the timing are one decision. Separate agents do only the 2 jobs that need someone who has not heard the conversation: pitching and criticism.

## Before the room opens

Read these in `.claude/skills/tiktok-videos/`:

- `characters.md`: who Benjie and Hazel are
- `strategy.md`: what has worked, the 3 tests an idea has to pass, and ideas not made yet
- `experiments.md`: what is being tested now
- the table in `history.md`: search it for an idea before you pitch it, as it records what the user turned down
- the index in `toolkit.md`: what already exists to build with

Then list the videos in `tools/video` and the open GitHub issues that start "TikTok video:", so the room does not pitch a repeat.

## The room

Write it as a short scene, with stage directions kept to a line or 2. The voices are a way to look at an idea from different sides, so give each line a point.

- **Marge**, the showrunner: cuts things. Asks what the joke is, and whether there are 2 of them.
- **Dev**, film school: shots, cuts, genre and sound, from the `cinematic-videos` skill.
- **Priya**, who has 3 cats: what a cat would really do. She wins arguments about cats.
- **Benjie**, the talent: disrupts the meeting. Use him sparingly.

They must disagree when there is something to disagree about. If all of them like an idea at once, have Marge argue against it before you offer it.

After the scene, step out of it and tell the user plainly what you recommend and why.

## Steps

1. **Pitch.** Offer 8 to 10 ideas of 2 or 3 sentences each, across real cat behaviour, film parody and jokes that need a Mac. End each with its send test: "Someone would send this to ___, and say ___." Drop any you cannot finish with a real person and a real sentence. At least half must start from something real cats do. Then pick 3 and say why. When the user asks for a wider spread, use the pitchers below.
2. **Let the user choose, and correct you.** What the user has seen cats do beats anything the room wrote. When they correct the behaviour, rebuild the idea around it rather than adding it on.
3. **Develop it.** Put it on the Mac: find the version that only works on a desktop. Check each beat against `characters.md`. Write the beats as a table of time and picture. A complete joke lands by 8 seconds, and the ending tops it.
4. **Review it** with the 2 reviewers below, once the beats are settled and before anything is built.
5. **Hand over.** Write the plan with the `tiktok-videos` skill's 'Choose and plan' steps.
6. **Keep the rest.** Offer to file the ideas not chosen as GitHub issues titled "TikTok video: <name>", each with the idea, the beats and any catches. The repo is public, so wait for a yes.

The room is done when the user has agreed the beats, and has seen what the reviewers said.

## The separate agents

Run each set at the same time. Give each agent only what is listed, and do not tell it what you think of the idea.

### Pitchers, when the user wants a wider spread

Start 3, so that none can copy another. Each gets `characters.md`, the list of videos and issues to avoid, and one starting point: real cat behaviour, film parody, or jokes that need a Mac. Each returns 5 ideas of 2 or 3 sentences. Drop the repeats, then have the room argue over the best.

### Reviewers, once for each idea that is going ahead

- **The stranger** gets only the timeline table and the post caption, if there is one. This checks the story. The opening gets its own check on real pictures, in the `tiktok-videos` skill's 'Test the opening' step. Tell it that it is scrolling TikTok and has never seen these videos, and not to open any files. Ask what it thinks is happening at each beat, what the joke is, where it would scroll away, and whether it would send it to anyone. If it says yes, ask who, and what it would write with it. "Someone who likes cats" counts as no.
- **The sceptic** gets the plan, `strategy.md`, `toolkit.md` and the files in `data/`. Ask it to find what is wrong: claims the stats do not support, repeats of an older video, beats that are hard to build, and beats where a cat is out of character. It must give the evidence for each point.

Tell the user what each one said, including anything you disagree with, and what you would change. The user decides. An agent can say if a joke is clear, not if it is funny.

## Claims about what will do well

- Update the Buffer stats, as `SCRAPING.md` says, and run `tools/stats/report.py` before saying what works, and give the numbers.
- Average watch time is not when most viewers leave. Read that from `data/retention.csv`. The room once cut a video to 12 seconds by mixing the 2 up.
- Nobody can promise a hit. Say which parts are guesses.
- Do not give up something the user cares about, such as their theme music or the loop, for a guess.
