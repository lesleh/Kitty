# Sprites, costumes and poses

Sprites only a video needs come from a Python script that its `.sh` runs in `draw_sprites`, as the skill says. These are the tricks those scripts and the scenes use.

**Do not use these scripts' cats in a new video as they are.** They draw Benjie and Hazel as they looked before they were redrawn at the end of December 2026. Take the trick, and draw it again on the current cats, from `tools/art/cat/benjie.py`, `benjie_side.py` or `hazel.py`.

## Sprite to a list of pixels

Reads a sprite's opaque pixels with their colours, so each pixel can move on its own. It is what the crumble, the burst and the pixels video are built on.

![Glowup at 5.7 s: the crumble, built on it](crumble.jpg)

- Where: `2026-12-04-glowup.swift:151` `opaquePixels`
- Used in: glowup at 5.5 s; blowup (`blowupPixels` at `2026-12-07-blowup.swift:122`); pixels (`2026-12-18-pixels.swift:168`); timber repeats the read in `timberHead` at `2026-12-14-timber.swift:163`
- Status: tied to glowup, borrowed by 2 videos
- To share: trivial; move it next to `sprite()` in `picture/sprites.swift`

## Build a pose shape by shape

The new pose appears one body part a beat, each with a dust puff, then the face, then the full coat.

![Glowup at 8.1 s: half built](shape-build.jpg)

- Where: `stages/glowup.py:64` `Partial`, `:80` `STAGES`, `:83` `build`; `2026-12-04-glowup.swift:293` `rebuilding`, `:68` `buildSpots`
- Used in: glowup at 6 to 11 s
- Status: tied to glowup
- To share: `Partial` works with any pose module in `tools/art` that draws through `Canvas`; `build` patches names in the sleeping pose only

## Rebuild a sprite row by row

The first row pops in cell by cell, then the other rows fill alternately up and down, slow then racing, each cell popping with a white flash.

![Pixels at 10.5 s: half the rows filled](row-fill.jpg)

- Where: `2026-12-18-pixels.swift:132` `fillTimes`, `:76` `rowOrder`, `:89` `rowStart`, `:94` `rowLength`, `:302` `pixelsDrawFilling`, `:232` `pixelsDrawGrid`
- Used in: pixels at 6 to 13 s
- Status: tied to pixels
- To share: generic for any 32-pixel sprite; the start cell and the gap kept for the nose become parameters

## Old version of a sprite from git

The cat exactly as the app drew it before a redesign, read from an old commit of the art script.

![Replay at 3.8 s: the old swat, short of the cursor](old-sprite.jpg)

- Where: `stages/replay.py:26` (runs `git show` on an old `tools/art/cat/sitting.py` and executes it); `stages/glowup.py:39` `before` (the old pose typed in as constants)
- Used in: replay at 2 to 6 s; glowup at 0 to 6 s and 18 to 20 s
- Status: tied to replay and glowup
- To share: the git approach in `replay.py` is the reusable one; a `stages/old.py <commit> <module> <function>` helper would cover both

## Props stamped onto a pose

A prop such as a bike pump or a phone is stamped into the cat's paws, and the cat ducks as he pushes; heart eyes replace the eyes.

![Blowup at 8.3 s: the pump in his paws](props-stamped.jpg)

- Where: `stages/blowup.py:81` `stamp`, `:97` `pumping`, `:89` `phone`, `:24` `EYE_HEARTS`, `:62` `PUMP`
- Used in: blowup at 6 to 12 s, 13 to 13.5 s and 19 s
- Status: tied to blowup
- To share: `stamp` is 6 lines; move it to `tools/art/pixels.py`

## Silhouette that changes shape

A black silhouette with glowing eyes grows bigger ears a step per beat, then a thinner tail, until it is another breed.

![Sphynx at 3.5 s: the third ear step](mystery-shape.jpg)

- Where: `stages/main.py` (shapes part way between 2 coats); `2026-12-02-sphynx.swift:73` `clueSprite`, `:99` `shapeClues`; the shared `Shot.mystery` draws the silhouette
- Used in: sphynx at 2.5 to 5 s and 19.55 s
- Status: tied to sphynx; the silhouette is shared in `picture/cat.swift`
- To share: `stages/main.py` could take any 2 coats as arguments

## Costume by repainting outside the face

Every frame of an animation is repainted as a costume, such as a dinosaur onesie, leaving an oval for the face.

![Dino at 1 s: the onesie](dino-costume.jpg)

- Where: `stages/dino.py:47` `costume`, used through `Pose.sprite` at `2026-12-16-dino.swift:151`
- Used in: dino throughout
- Status: tied to dino
- To share: generic for any animation

## Hair over the head

An emo side fringe and eyeliner sit over the sit and knead frames, with a flick on some beats.

![Phase at 13.4 s: the fringe](emo-fringe.jpg)

- Where: `stages/phase.py:160` `fringe`, drawn at `2026-12-11-phase.swift:239` to `:245`
- Used in: phase from 10.67 s, with flicks at 13.33 and 15 s
- Status: tied to phase
- To share: fits only the sit and knead heads

## Hats that stay on the head

A Santa hat and antlers stay on the cats' heads through every pose and rotation, and the hat can fly from one cat to the other.

![Timber at 17 s: the hat on the calico's antlers](headwear.jpg)

- Where: `2026-12-14-timber.swift:164` `timberHead` (finds the top of the head in the sprite's pixels), `:196` `Headwear`, `:204` `timberHeadPoint`, `:213` `drawHeadwear`, `:576` `TimberHeadwear`; `stages/timber.py:186` `shaded`, `:219` `HAT`, `:260` `ANTLERS`
- Used in: timber throughout, with the toss at 14 to 16.6 s and 19 to 19.6 s
- Status: tied to timber
- To share: a strong candidate for `picture/cat.swift`, since it needs only `sprite()` and `Pose`; the sprites would move to a shared stage

## Silent film costumes

Benjie in a bowler and monocle, the calico in a feathered headband, and the mouse in a top hat, each with poses of their own, and a wind-up train with a turning key.

![Silent at 21.3 s: Benjie, the train and the calico](period-costumes.jpg)

- Where: `stages/silent.py:106` `benjie`, `:128` `hero_poses` (polish, straighten his hat, bow, brace), `:147` `side_on`, `:158` `calico` (tied, looking sideways, looking down), `:210` `villain`, `:237` `villain_poses` (creep, tie, rub his paws, stare), `:261` `scurry`, `:339` `train`
- Used in: silent throughout
- Status: tied to silent
- To share: run `stages/silent.py` in `draw_sprites` to borrow them. Benjie's costume is only on the ginger cat. Her annoyed face is ears back, a flat mouth and half-closed eyes, as the app's mouth turns up at the corners

## Masks and capes

A mask with tall ears and a 4-frame billowing cape, drawn as filled shapes for any pose.

![Catman at 48.1 s: the mask and cape](hero-reveal.jpg)

- Where: `stages/catman.py:65` `shape`, `:136` to `:185` masks, `:188` to `:246` capes, `:88` `padded`
- Used in: catman throughout
- Status: tied to catman
- To share: `shape` and the cape generators are general costume tools for `tools/art`

## Sad eyes and a frown

Drooping lids, brimming eyes and a downturned mouth, and the sleeping pose with its eyes open.

![Lonely at 8.5 s: teary eyes under the cloud](sad-eyes.jpg)

- Where: `stages/lonely.py:31` `EYE_SAD`, `:40` `EYE_TEARY`, `:49` `MOUTH_FROWN`, `:99` `lying`; `2026-12-10-lonely.swift:210` `LonelySadEyes`
- Used in: lonely at 3.75 to 14 s; typing
- Status: tied to lonely, borrowed by typing through `2026-12-14-typing.sh`
- To share: ginger only; move the sprites to the app's art or `stages/main.py`

## New poses from old ones

A sprite turned a quarter so the cat dives head first, and a flat sploot made from the walking frames.

![Typing at 19.4 s: the calico diving back into Messages](dive-back.jpg)

- Where: `stages/typing.py:54` `turned_down`, `:39` `SPLOOT`
- Used in: typing at 2.25 to 3.5 s and 19.25 to 19.5 s
- Status: tied to typing
- To share: `turned_down` is 3 lines for `stages/main.py`

## Carried by the scruff

The cat hangs limp from the cursor and swings; the back legs and tail lag the swing, and the eyes are flat and fed up.

![Install at 2.3 s: at full sway](scruff-carry.jpg)

- Where: `stages/install.py` (`SWINGS`, `EYE_FED_UP`); `2026-12-03-install.swift:424` `installCarry`
- Used in: install at 2 to 3.5 s
- Status: tied to install
- To share: draws only the ginger coat

## Headphones and an outline

Headphones over the cheeks, with any sprite ringed in the outline colour.

![Waves at 14.2 s: bopping in headphones](headphones.jpg)

- Where: `stages/waves.py:49` `headphones`, `:34` `outline`; `2026-12-09-waves.swift:130` `bop`, `:208` `wavesGinger`
- Used in: waves at 0 to 3.5 s, 14 to 19.5 s and 34 to 40 s
- Status: tied to waves
- To share: `outline` belongs in `tools/art/pixels.py`
