# Benjie's and Hazel's new faces

Drawn on 28 December 2026. Benjie got a new body on 29 December, and every face here was drawn again on it. The app and new videos use them. Videos dated up to 29 December 2026 were made with older art, so do not take sprites, positions or frame counts from them: see 'Older videos may have the wrong sprites' in the main README.

The drawings the app uses are in `tools/art/cat/benjie.py`, `benjie_side.py` and `hazel.py`, with all 84 of Benjie's poses and 76 of Hazel's. The scripts here import them and add what the app does not use: Benjie's moods and goofy animations, in `faces.py`; his looks, sleeping variations and in-betweens, in `poses.py`; and Hazel's expressions and in-betweens, in `hazel.py`.

## Draw Benjie's faces

```bash
python3 tools/video/faces/faces.py build/faces            # every face as a 56 by 42 sprite
python3 tools/video/faces/faces.py build/faces --videos   # and every animation as a silent, looping video
```

`faces.py` holds every drawing in `FACES` and every animation in `ANIMATIONS`. To change the timing, change the seconds there.

| Animation | What happens |
|---|---|
| `blep` | Tilted and cross-eyed, he licks his nose twice and forgets to put his tongue away. The user's pick |
| `brain-cell-logging-off` | An ear flops, one eye shrinks and his tongue slides out |
| `forgot-how-to-blink` | One eye, then the other, then both in the wrong order |
| `something-on-his-nose` | Cross-eyed, 2 licks, then he shakes his head |
| `sneeze` | A long build-up, a sneeze that puffs up his tail, then a daze |
| `want-then-startled` | He wants something, wiggles, then gets a scare: a hop, a puffed tail and a shiver |

The moods are `normal`, `happy`, `want`, `brain-cell`, `sly`, `startled`, `offended`, `angry`, `miffed-right`, `miffed-left` and `heartbroken`. There are 2 spare scared faces, `startled-slits` and `worried`.

## What the user decided

- The style is the glossy eyes with green underneath, drawn at first on the 32-pixel sprite he had then. It was option B of the 6 in `explorations/03-style-options.png`.
- Small pupils in a ring of green are "too googly". `startled` keeps the glossy eyes, and his ears, tail and body show the scare.
- Changes between faces need in-between drawings.
- `miffed` is slightly annoyed at the cursor or the other cat: flat lids, puffed cheeks and a sideways look, still adorable. Slanted lids read as properly angry, so that face became `angry`. A pout with big eyes was too sad.
- The tilt with 2 eyes the same size beat the one with a smaller eye.
- The animations are good. The sounds are not: the first beeps were turned down, and the user set sound aside before judging the 3 sets in `previews/lick-sounds.mp4`. ElevenLabs is the fallback.

`previews/posted-photo.png` was posted to TikTok on 28 December 2026 with the text "be honest. is he cute".

## All Benjie's poses

```bash
python3 tools/video/faces/poses.py build/poses    # every pose, look, sleeping face and in-between as a sprite
python3 tools/video/faces/clips.py build/poses    # silent clips to judge the movement by
```

`POSES` is named after the app's images and keeps their frame order. Every drawing has its eyes in place. The app lays the eyes over `sit` and `knead` itself, and for Hazel over `dangle` and `fall` too, so `animations()` in the art scripts draws those without eyes. What the user decided:

- **Looking around:** the black slides left or right inside the eye, and the whole eye moves up or down a pixel. Only his eyes move, not his head. Straight ahead must keep the green strip along the bottom.
- **Side-on:** his head turned nearly side on, so you see only part of his other eye.
- **Hunting:** ears back and enormous pupils, with his usual small smile. The mad grin he had at first looked "crazy" on the new body.
- **Laughing and yawning:** his jaw drops, so an open mouth has a chin under it. The app cannot tip his head back, so its yawn keeps his head level.
- **Asleep:** properly asleep is the normal one. One eye open, tongue out and mouth open are extras.
- **Body:** a kitten's, with tall ears and tufted cheeks. The user picked one sitting drawing and one side-on drawing out of several. Bodies built from plain shapes were "ugly", so make a new pose by moving the parts of those 2.

In the app, a sulk has a flat mouth as well as the fed-up eyes, or he would smile through it, and falling uses the scared eyes. The app does not have the start of the yawn, or any of the other in-betweens.

## Hazel

```bash
python3 tools/video/faces/hazel.py build/hazel          # every expression, pose, look and in-between as a sprite
python3 tools/video/faces/hazel_clips.py build/hazel    # silent clips to judge the movement by
```

She is an adult and he is 5 months old, so she has a build of her own and is not Benjie in other colours. The user picked build C of `explorations/15-hazel-builds.png`: "super cute". She is taller, with a smaller head, cheek tufts, a longer back and a big tail.

- **Expressions:** `normal`, `slow-blink`, `pleased`, `glance`, `fed-up`, `excuse-me`, `cross` and `play`. The user loves `excuse-me`, with one big eye and one lowered lid.
- **Poses:** a smirk when she hunts, fed up when held by the scruff, and deadpan when she falls.
- **Arms:** short and thick with round paws, and shoulders that run into her chest. The first ones were thin with no paws, and the user said they looked weird.
- **Sizes:** her frames are 36x36 facing you, 48x36 side-on, 40x36 asleep, and 36x38 held or falling. The app needs 1 size, so `animations()` puts them all on 48x36, with her feet and tail drawn up a little when she is held.
- **Mouths:** her meow, yawn and tongue were drawn for the app after the user approved the rest, so they have not picked them.
- The user has not said whether her patches match the real Hazel's.

The app icon is Benjie with his hunting face and the cursor's arrow in his mouth. The user picked it on 28 December 2026 over happy closed eyes, the glossy eyes straight ahead, and a sideways look.

## Not done yet

- the black, brown tabby and Sphynx cats, which are still in the old style
- the in-betweens and extra moods in the app
- in-betweens for changes of body, such as sitting to walking, and a skid after a run

## The other folders

- `previews/poses/`: the sheets and clips of all his poses, with their in-betweens
- `previews/hazel/`: the sheets and clips of Hazel
- `previews/` shows Benjie's old body. The sheets and clips the user saw. `miffed-and-angry.png` shows `miffed-left`, `miffed-right` and `angry`, in that order. `want-then-startled-on-dock.mp4` is the scare on the desktop
- `explorations/`: what was tried on the way. The user called the cartoon faces ugly, and pulled back from the close-up head to redraw the face at its own size. The button eyes were drawn after a mix-up over which option was C. The 3 scripts there each take a folder that already exists
