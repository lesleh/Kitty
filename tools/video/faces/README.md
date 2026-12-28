# Benjie's new faces

Drawn on 28 December 2026. The app and the posted videos still use the old face.

There are 2 sets here: his moods and goofy animations, in `faces.py`, and all 76 of the app's poses with the new face, in `poses.py`.

## Draw them

```bash
python3 tools/video/faces/faces.py build/faces            # every face as a 32-pixel sprite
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

- The style is the glossy eyes with green underneath, on the same 32-pixel sprite. It was option B of the 6 in `explorations/03-style-options.png`.
- Small pupils in a ring of green are "too googly". `startled` keeps the glossy eyes, and his ears, tail and body show the scare.
- Changes between faces need in-between drawings.
- `miffed` is slightly annoyed at the cursor or the other cat: flat lids, puffed cheeks and a sideways look, still adorable. Slanted lids read as properly angry, so that face became `angry`. A pout with big eyes was too sad.
- The tilt with 2 eyes the same size beat the one with a smaller eye.
- The animations are good. The sounds are not: the first beeps were turned down, and the user set sound aside before judging the 3 sets in `previews/lick-sounds.mp4`. ElevenLabs is the fallback.

`previews/posted-photo.png` was posted to TikTok on 28 December 2026 with the text "be honest. is he cute".

## All his poses

```bash
python3 tools/video/faces/poses.py build/poses    # every pose, look, sleeping face and in-between as a 32-pixel sprite
python3 tools/video/faces/clips.py build/poses    # silent clips to judge the movement by
```

`POSES` in `poses.py` is named after the app's images and keeps their frame order. Every drawing has its eyes in place, but the app lays the eyes over `sit`, `knead`, `dangle` and `fall` itself, so it needs those 4 without eyes. What the user decided:

- **Looking around:** the black slides left or right inside the eye, and the whole eye moves up or down a pixel. Only his eyes move, not his head. Straight ahead must keep the green strip along the bottom.
- **Side-on:** turned a little away, with the big eyes. A smaller set was drawn and turned down.
- **Hunting:** enormous pupils, with a mad grin when he crouches, swats, pounces or runs. The user called the hunting, fed-up and yawning faces a temporary choice, so expect changes.
- **Asleep:** properly asleep is the normal one. One eye open, tongue out and mouth open are extras.
- The body stays as it was for now. The faces come first.

When the app takes these: a sulk needs the flat mouth as well as the fed-up eyes, or he smiles through it. The start of the yawn is a drawing the app does not have. Falling uses the scared eyes, where the app has open eyes looking down.

## Not done yet

- putting him in the app, or in the video renderer
- in-betweens for changes of body, such as sitting to walking, and a skid after a run
- Hazel, who needs drawings of her own. The half-closed eyes of option D were the idea

## The other folders

- `previews/poses/`: the sheets and clips of all his poses, with their in-betweens
- `previews/`: the sheets and clips the user saw. `miffed-and-angry.png` shows `miffed-left`, `miffed-right` and `angry`, in that order. `want-then-startled-on-dock.mp4` is the scare on the desktop
- `explorations/`: what was tried on the way. The user called the cartoon faces ugly, and pulled back from the close-up head to redraw the face at its own size. The button eyes were drawn after a mix-up over which option was C. The 3 scripts there each take a folder that already exists
