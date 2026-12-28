# Benjie's new faces

Drawn on 28 December 2026. The app and the posted videos still use the old face.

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

## Not done yet

- his walk, run, crouch, pounce, swat, groom and sleep in the new style
- eyes that follow the cursor, which the app needs
- a face of her own for Hazel. The half-closed eyes of option D were the idea
- in-betweens for `happy`, `sly`, `offended`, `angry`, `miffed` and `heartbroken`

## The other folders

- `previews/`: the sheets and clips the user saw. `miffed-and-angry.png` shows `miffed-left`, `miffed-right` and `angry`, in that order. `want-then-startled-on-dock.mp4` is the scare on the desktop
- `explorations/`: what was tried on the way. The user called the cartoon faces ugly, and pulled back from the close-up head to redraw the face at its own size. The button eyes were drawn after a mix-up over which option was C. The 3 scripts there each take a folder that already exists
