# Kitty

A pixel-art cat that lives on your Mac desktop. It watches your cursor, swats at it when it gets close, greets you with a heart when you click it, plays with a ball of yarn, wanders about, and curls up to sleep when you leave it alone.

![The ginger cat sitting, swatting, meowing with a heart, asleep and walking, then the calico, black, brown tabby and Sphynx cats](docs/kitty.png)

## Behaviour

The cat lives on top of the Dock, above your other windows, on every desktop. It stays between the Dock's ends, and when the Dock grows or shrinks as apps open and quit, the cat moves with it. With the Dock hidden it sits on the bottom of the screen, and with the Dock at the side it has the whole width of the screen. It stays on the screen with the Dock. It gets out of the way of full-screen apps, videos and games, and comes back when you leave them.

- Its eyes follow the cursor. When the cursor comes within 150 points, its pupils go wide.
- Move the cursor beside it and it crouches, flattens its ears and swats with the paw on that side, then pauses before the next swat. A cursor that stays still is safe.
- It blinks every 2 to 6 seconds, flicks its tail every 3 to 8 seconds, twitches an ear now and then, and sometimes forgets its tongue is out.
- Click it and it hops, opens its mouth in a silent meow, and shows a heart. Three clicks in a row and it purrs instead.
- Rest the cursor on its face and it kneads, treading with its front paws and purring.
- Leave the cursor still a little way off and it kneels, flattens its ears, wiggles its back end, and pounces.
- Every so often it grooms itself, or gets the zoomies and sprints across its patch.
- Right-click it and select **Give yarn** for a ball of yarn. The cat bats the ball along the top of the Dock and runs after it, as far as the ball goes. It swats a ball on the ground, hops to swat one a little higher, and waits underneath one that is out of reach. It misses about one swat in 7. A ball pinned against the end of the Dock gets hooked back out over the cat's head. After 20 to 30 seconds of play it gets bored and walks home. A bat never sends the ball higher than one cat height.
- Now and then a ball of yarn rolls in on its own, every 10 to 30 minutes while the cat is awake.
- Grab the ball with the cursor to carry it anywhere above the Dock, or throw it. The harder you throw, the higher and further it goes, bouncing off the ends of the Dock and the top of the screen. Stop moving the cursor before you let go and the ball just drops. Picking the ball up starts a new game, even with a bored cat.
- While you hold the ball, the cat chases it and swats at it. Lift it higher than one cat height and the cat sits where it is and watches it. Time you hold the ball does not count towards the cat getting bored. A ball nobody touches for 2 minutes fades away.
- Drag it to move it. It hangs by the scruff from the cursor, looking fed up. Swing it from side to side and its body swings under its head, while its legs and tail swing a moment behind and keep going after its body settles. Let go in the air and it falls back onto the Dock, legs splayed and reaching for it, and lands crouched. Then it sulks, still fed up, for a few seconds, and swats the cursor straight away if it moves within reach. A pat makes up for it. Wherever it lands becomes its new home, and it starts there next time you open Kitty.
- Every 8 to 20 seconds it may walk to a new spot, up to 150 points either side of home. Walks never take it off the Dock.
- After 20 to 40 seconds without mouse movement it curls up and sleeps. Move the mouse to wake it, and up to a second and a half later it yawns and stretches.
- Every 5 to 15 minutes in the day, more often at night and less in the evening, it takes a nap of 40 seconds to 2 minutes, even while you use the mouse. A pat wakes it early.
- Like a real cat, it is sleepier at night (11pm to 7am) and livelier in the evening (6pm to 11pm).

There are five cats to choose from: a ginger and white tabby, a calico, a black cat with ghost stripes, a brown tabby, and a hairless Sphynx. To choose, right-click the cat and select **Settings…**, then select a cat to turn it on or off. You can have up to two cats on the desktop at once. Turning on a third swaps out the one you chose first, and the new cat takes its place. The cats change straight away.

Each cat has its own spot on the Dock and goes its own way, and each dozes off and wakes at its own times. Two cats never sit on top of each other: a cat that stops on top of the other shuffles aside. They share one ball of yarn, and both chase it.

Every 1 to 3 minutes, if both cats are awake and sitting about, they play together. Either they meet in the middle and slap paws, taking turns, the cat on the left first, or one runs back and forth along the Dock while the other chases it.

Kitty has no Dock icon. Right-click the cat for **Give yarn**, **Settings…** and **Quit Kitty**. The same items are on the cat icon in the menu bar, but on a Mac with a notch that icon can be hidden when the menu bar is full. Opening Kitty again while it is running also shows Settings.

## Building and running

Kitty needs macOS 14 or later. It has been tested only on macOS 26. The project was made with Xcode 27.2, and older versions of Xcode are untested.

To run it from Xcode:

1. Open `Kitty.xcodeproj`.
2. Under **Signing & Capabilities** for the Kitty target, choose your own team.
3. Select **Run**.

To build it from the command line without an Apple Developer team, sign it ad hoc:

```bash
xcodebuild -project Kitty.xcodeproj -scheme Kitty -configuration Release -derivedDataPath build CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= build
```

Then open the app:

```bash
open build/Build/Products/Release/Kitty.app
```

## Changing the art

The art is drawn by Python scripts in `tools/art`. Most poses are blocked out from simple shapes (ellipses, triangles and thick lines), then outlined and shaded automatically, then finished with hand-placed pixels such as eyes, stripes and the muzzle. Benjie's and Hazel's are made by moving the parts of 2 drawings each, one sitting and one side on.

| Script | What it draws |
|---|---|
| `cat/benjie.py` | Benjie, the ginger cat: his face, and every pose where he faces you, sleeps or is off the ground |
| `cat/benjie_side.py` | Benjie side on: his 8-frame walk, his 6-frame gallop, the leap, the stretch and the crouch before a pounce |
| `cat/hazel.py` | Hazel, the calico cat: her face, and every pose where she faces you, sleeps or is off the ground |
| `cat/hazel_side.py` | Hazel side on, with the same steps as Benjie on a longer body, and the brushes for her fur and tail |
| `cat/sitting.py` | The sitting cat, its tail positions and swats, and the eyes and mouth |
| `cat/walking.py` | The cat side on: its four-frame walk cycle, its gallop, the wind-up to a pounce, the leap and the stretch |
| `cat/sleeping.py` | The curled-up sleeping cat, breathing in and out |
| `cat/dangling.py` | The cat held up by the scruff: every lean of its body, each with every swing of its legs and tail |
| `cat/palette.py` | The cat's colours, one letter for each |
| `cat/coat.py` | Recolours the ginger fur into other coats, using patches tied to body parts |
| `cat/effects.py` | The heart, the purr and the sleep Zs |
| `toys/yarn.py` | The ball of yarn, with a frame for each pixel it rolls |
| `toys/export.py` | The toys' colours and everything the build needs from them |
| `mouse/mouse.py` | The brown mouse: its 2-frame scurry, sitting up, and its head and eyes for peeking out of the hole |
| `mouse/hole.py` | The mouse hole, an arch on the ground, opening in 4 frames |
| `mouse/export.py` | The mouse scene's colours and everything the build needs from it |
| `icon.py` | The app icon: the cat with the arrow in its mouth, as an Icon Composer document |
| `cat/export.py` | Everything the build needs from the cat: its coats, animations, face and effects |
| `shapes.py` | Turns shapes into outlined, shaded pixels |
| `pixels.py` | Grid helpers and PNG output |
| `build.py` | Writes the images and the Swift file for every species, and the app icon |

The ginger and the calico are cats of their own, Benjie and Hazel, listed in `OWN_CAT` in `cat/export.py`. Their frames are bigger than the other cats' 32 by 32 pixels: 60 by 46 for Hazel, and 56 by 42 for Benjie, because their gallops are long and they hang at full stretch when they are held. Their windows in the app are bigger to match. All of one cat's frames must be the same size, with its middle in the middle of the frame and its head in the same place in every pose that the app draws eyes on. Their heads are higher when they are held or falling, so those frames have their eyes drawn in, and `OWN_EYES` in `cat/export.py` tells the app not to draw them again. Each has both eyes in 1 image, so the app draws it once.

Benjie and Hazel walk and run in more frames than the other cats, so they have their own timings, `CatTuning.smoothSteps`. If you change how many frames they have, change them there too. A test checks that they match.

The pose scripts draw the shared cat, in ginger fur. Every other coat is those poses recoloured. They can still draw the older ginger and calico cats, which the videos made before 29 December 2026 use. Each pose module defines where its calico patches go, because the body parts sit in different places in each pose.

The black cat, the brown tabby and the Sphynx repaint the whole cat, muzzle included, using the colour maps in `REPAINTS` in `cat/coat.py`. These coats get their own mouths, because the shared mouths have a cream muzzle. The brown tabby also adds stripes by body part, from `STRIPES` in `cat/coat.py`. The Sphynx turns the stripes into wrinkles.

The Sphynx also has a different shape: bigger ears and a thinner tail, from `SHAPES` in `cat/coat.py`. Each pose draws its ears and tail through `coats.ear` and `coats.tail`, which apply the shape. Bigger ears are too big for the hand-placed pink inside the usual ears, so their pink is worked out from each ear's shape.

Each cat has its own eye colour: green for Benjie, amber for Hazel, yellow-gold for the black cat, hazel for the brown tabby and aqua for the Sphynx. The shared poses draw green irises, and `EYES` in `cat/coat.py` maps them to each coat's colours. A coat gets its own eye images only where its eyes look different, so eyes with no iris showing, such as closed ones, stay shared.

The scripts draw with letters, one for each colour. `cat/palette.py` lists the colour of each letter. A `.` is transparent, and `_` marks the ground shadow, which the app draws itself so that the shadow stays on the ground when the cat hops.

After changing a script, rebuild the art. This writes a PNG image for every frame, eye, mouth and effect into `Kitty/Assets.xcassets/Cat`, writes `Kitty/Pets/Cat/CatArt.swift` to say which image is which, does the same for the toys in `Kitty/Assets.xcassets/Toys` and `Kitty/Toys/ToyArt.swift` and for the mouse scene in `Kitty/Assets.xcassets/Mouse` and `Kitty/Mouse/MouseArt.swift`, and redraws the image at the top of this README:

```bash
python3 tools/art/build.py
```

The build also writes the app icon, `Kitty/AppIcon.icon`. This is an Icon Composer document: a background colour for the light and dark appearances, and 3 layers drawn as SVG images (the cat, the arrow, and the corners of the mouth that close over it). Each layer is its own Liquid Glass group, which macOS 26 and later draw with highlights and shadows. For older versions of macOS, Xcode flattens it into images when it builds the app. To try changes to the glass, open a copy in Icon Composer, then copy the settings you want into `tools/art/icon.py`.

Do not edit the images, the app icon or `Kitty/Pets/Cat/CatArt.swift` by hand, because the next build overwrites them. To check that they match the scripts, run the build with `--check`. It exits with status 1 if any file is out of date, or if the asset catalog or the app icon has a file the build no longer makes.

## Checking a change

Run every check a change must pass: lint, the art check, the build and the tests.

```bash
./scripts/check.sh
```

The tests are in `KittyTests`. Behaviour tests drive the pet through `PetSim`, which runs it in fake time with seeded randomness and reports what would be drawn. To run only the tests, select **Product > Test** in Xcode.

Kitty runs in the App Sandbox and has no network entitlement, so it cannot reach the network. To prove it, run:

```bash
./scripts/check-sandbox.sh
```

The script builds a debug Kitty and checks 3 things. The signed app must have the sandbox entitlement and no network entitlement. The kernel must report the running app as sandboxed. A request the app makes must fail, while the same request from the script works. For the last check, the script attaches `lldb` to the app and has it run `curl`, which inherits the app's sandbox. The cat appears on screen for a few seconds while it runs. The script exits with status 1 if any check fails.

## How it works

Thirty times a second, `PetController` gathers what the pet senses into a `World`: the time, the cursor, the pet's position, the ends of the Dock, and any clicks or drags since the last tick, and the ball of yarn if one is out. It hands the `World` to the pet's `Brain`, moves the window by however far the pet walked, and the view draws the brain's current `Pose`.

The ball of yarn has a small window of its own. `Playroom` owns the ball: it brings one out, passes on the pet's bats and the cursor's throws, and moves it with `Yarn`, which makes it fall, bounce and roll to a stop. The brain reports a bat in a `BrainStep`, along with how far the pet moved.

The brain runs 2 kinds of behaviour:

- **Actions** do one thing at a time with the whole body: Idle, Held, React, Sleep, WakeUp, Wander, Zoomies and, for the cat, Purr, Swat, Groom, Knead, Pounce and PlayWithYarn. Each has a priority. A higher-priority action can take over if it interrupts or if the running action gives way, as Idle always does.
- **Details** add small touches to a sitting pose: LookAtCursor, Blink, Sulk and, for the cat, HuntingEyes, TailSwish, EarTwitch and Blep.

While you hold the pet, `Held` swings it with `Dangle`: two weights on rods hanging from the cursor, one for the body and one for the legs and tail. The angle of each picks the dangling frame to draw.

A `Pose` is only what to draw: an animation, a frame, the eyes, the mouth and any effects such as the heart. Each is a name from the pet's art, so the engine needs no list of what a pet can look like. `PoseRenderer` draws the pose with the chosen pet's `PetArt`.

The art build generates a constant for every name in a species' art, such as `Cat.Animation.walk` or `Cat.Eyes.happy`. The species passes these names to the behaviours any pet can use, so those behaviours know nothing about cats.

The reasons for this design are in [ADR-001](docs/decisions/ADR-001-pet-behaviour-as-actions-and-details.md) and [ADR-002](docs/decisions/ADR-002-pet-art-as-image-assets-with-names-from-the-art.md).

| Folder | What it holds |
|---|---|
| `Kitty/App` | The app, the floating windows for the pet and the ball of yarn, drag handling, hiding during full screen, the saved spot and the Settings window |
| `Kitty/Engine` | `World`, `Brain`, the `Action` and `Detail` protocols, `Pose` and the names it uses, `Clip` and `Playback` for animation timing, `Dangle` for swinging a held pet, and `Randomness` |
| `Kitty/Behaviours` | Behaviours any pet can use, with nothing species-specific in them. Each is given the names of what to draw |
| `Kitty/Pets` | `Pet` (the choices in Settings), `Species`, `Hop` and `PetArt` |
| `Kitty/Pets/Cat` | The cat: `Cat`, `CatTuning` with every number that shapes its behaviour, cat-only behaviours, and the generated `CatArt.swift` with the names of everything the art can draw |
| `Kitty/Toys` | `Yarn`, how the ball moves, and `Playroom`, which looks after it. The generated `ToyArt.swift` names the ball's images |
| `Kitty/Mouse` | The generated `MouseArt.swift`, which names the images of the mouse and its hole. Nothing draws them yet |
| `Kitty/Rendering` | `PetView`, `YarnView`, `PoseRenderer`, and `Sprite`, which loads an image from the asset catalog and draws it with square pixels |

## Adding a pet

A new coat for the cat is mostly art:

1. Either add the coat's patches in each pose script in `tools/art/cat`, as `patches` in each one does for the older calico, or add a colour map for the whole cat to `REPAINTS` in `tools/art/cat/coat.py`, as the black cat does. For a cat of a different shape, such as the Sphynx, add its ears and tail to `SHAPES`. For a cat drawn from scratch, give it a script with `animations()` and `face()`, as Hazel has, and add it to `OWN_CAT`.
2. Add the coat's name to `COATS` in `tools/art/cat/coat.py`, with its eye colours in `EYES`, and a line about it to `COAT_DOCS` in `tools/art/cat/export.py`. New eye colours need their own letters in `tools/art/cat/palette.py`.
3. Run `python3 tools/art/build.py`.
4. Add a case to `Pet` in `Kitty/Pets/Pet.swift`, with the cat as its species and the new coat as its art.

The Settings window shows the new pet automatically.

A new species needs its own art and behaviours:

1. Draw its poses in a new folder under `tools/art`, with its own `palette.py` and an `export.py` like the cat's, and add the export to `SPECIES` in `tools/art/build.py`. Its art must include a `sit` animation, which stands in for any animation it lacks. Its `EFFECTS_ROWS` sets the space above it for effects, and its `showcase()` adds frames to the image at the top of this README.
2. Put behaviours only this species uses in `Kitty/Pets/<Species>`, and reuse the ones in `Kitty/Behaviours`.
3. Add a type that conforms to `Species`, giving its hop when patted and building a `Brain` from its actions and details. Pass the reused behaviours the names generated from its art. One action must give way, as Idle does.
4. Add a case to `Pet`.
5. Add behaviour tests, as `KittyTests` does for the cat.

## Making the TikTok videos

`tools/video` makes vertical videos of the cats for TikTok and other short-video apps. It draws the cats from the app's own sprites, sitting on the Dock of a desktop screenshot, with captions, music and sound effects. It needs ffmpeg. All the videos use the same music, a 20-second theme, and most are 20 seconds long. The mouse and panic videos play the theme's first and last bars around music of their own, and the vfx video plays the theme twice.

### Older videos may have the wrong sprites

> [!WARNING]
> Do not use a video dated up to 29 December 2026 as the base for a new one without updating its sprites. Benjie got a new body that day, and those videos were made for his old one. Hazel got hers on 1 January 2027. `broccoli` and `newyear`, made in between, have been updated, so they come out with the new Hazel and not as they were posted.

What goes wrong if you copy from one:

- **Size:** Benjie's frames are now 56 by 42 pixels, and Hazel's are 60 by 46. Older code often assumes 32 by 32, so a close-up is off-centre and anything placed on his head or face misses.
- **Movement:** he now has 8 walk frames and 6 run frames. Older code counts 4 and 2, so his legs skip. Use `walkFrames` and `runFrames` in `Coat.layout`.
- **Costumes and extra poses:** the older scripts in `stages/` draw them on the old bodies. Draw them again from `tools/art/cat/benjie.py`, `benjie_side.py`, `hazel.py` or `hazel_side.py`.

What you get if you render an older video again:

- **Dated up to 28 December 2026:** Benjie and Hazel as they used to look, from `old-cats/`, so it comes out as it was posted. To choose for one video, set `old_cats=true` or `old_cats=false` in its script.
- **`2026-12-29-wannasee.sh`:** the wrong sprites. It was made for a Benjie who lasted a day, with the new face on the old body, and he is not kept. His close-up is now off-centre. Keep the finished file.

Rendering any of these prints a warning. A new script dated 29 December 2026 that is made for the new body sets `new_benjie=true` to turn it off.

Each video has its own script and its own Swift file, named for the day it was made, such as `2026-12-02-yarn.sh` and `2026-12-02-yarn.swift`. The script makes only that video.

| Script | What it shows |
|---|---|
| `2026-12-01-cursor.sh` | The cat versus the cursor: swats, pats, a pounce, zoomies and a nap |
| `2026-12-02-coats.sh` | The four coats one at a time, ending on a mystery cat and "which colour next?" |
| `2026-12-02-sphynx.sh` | A guessing game: a mystery cat changes shape one clue at a time, then turns out to be the Sphynx on the music's drop |
| `2026-12-02-yarn.sh` | The cat plays squash with a ball of yarn against the edge of the screen, then swats it in mid-air on the music's drop |
| `2026-12-03-install.sh` | The cat bursts out of the app icon in the Dock, is carried by the scruff, gets the zoomies and pounces on the cursor, then changes into every coat on the music's drop |
| `2026-12-03-music.sh` | How the theme is built: the tempo, chords, arpeggio, drums, bass and tune, each alone under a piano roll, then all together through the drop. 46 seconds, with no sound effects |
| `2026-12-04-mouse.sh` | The cat spots a mouse out of its hole and chases it up and down the Dock to music that keeps speeding up, then the mouse dives into its hole on the drop and the music stops dead |
| `2026-12-04-panic.sh` | How to make music panic, in 4 steps: the theme turns into the chase music one change at a time, with pixel keys lighting up for each note, and the cat reacts to each |
| `2026-12-04-glowup.sh` | A deadpan go at improving the sleeping cat: the old pose is circled, deleted pixel by pixel and rebuilt one shape a beat, and the verdict on the drop is "marginally" |
| `2026-12-05-dangle.sh` | The cat hangs from the cursor by the scruff and swings, a rewind shows how stiff picking it up used to be, then its physics rods and its 35 dangling frames. On the drop she is swung across the Dock, put down, and swats the cursor |
| `2026-12-05-morph.sh` | Phone footage of the real app on a real Mac flattens into the rendered video of the same take, which matches it frame for frame, then tilts back into the footage before the loop. Needs the footage and a screenshot of the filming Mac's screen |
| `2026-12-06-replay.sh` | A sports-style instant replay of the swat: the old cat misses a cursor out of reach, then the new swat in slow motion from two angles, with telestrator lines, until the paw meets the cursor on the drop |
| `2026-12-07-grounded.sh` | The cat cannot float in mid-air any more: a rewind shows him floating where he was put, then he is dragged against the end of the Dock, shuffles over when an app quits and the Dock shrinks, and falls from the top of the screen onto the Dock on the music's drop |
| `2026-12-07-blowup.sh` | The cat pats a heart bar stuck at 5 likes in 200 views, then works a bike pump to add views one at a time. Before the drop his views and notifications race up while he refreshes his phone and swells like a balloon. On the drop he blows up into his own pixels, then puts himself back together and starts again |
| `2026-12-08-vfx.sh` | A breakdown of how the blowup video's cat explodes: the burst replayed with one more effect each time, and overlays showing how each works, from the cut-out into squares to the arcs, the landings and the rebuild. On the second drop every effect plays at once. 40 seconds, the theme twice |
| `2026-12-08-playfight.sh` | Opens on a photo of the real calico and ginger asleep together, then cuts to the two pixel cats on the Dock slapping paws while code types itself in an editor. He sits on her, they square up, and on the music's drop he bolts and she chases him. They doze off a beat apart, then it cuts back to the photo. Needs the photo |
| `2026-12-09-made.sh` | How the videos are made. The cat slams a door on the code, then gives in, and the camera goes through the doorway: a timeline of cue times, a scene asked what is on screen at a time, a frame taken apart into layers and pasted back together a sprite at a time, a strip of frames that speeds up until it plays and runs into ffmpeg, and the melody on its own with the maths for one note. The code it shows is read from the source as it renders. On the second drop every cat slams the door. 40 seconds, the theme twice |
| `2026-12-09-waves.sh` | How notes become waves. The ginger cat bops in headphones on the sides of his head, with the melody's notes floating off them by name, then the camera dives into a cup. The melody's first notes play slowly, each named with its frequency and drawn as its wave, then at full speed along a scrolling lane of notes. The same notes then play as a square wave and as a triangle, 2 seconds each, with the line of code that picks the shape lit. The bass gets the same, then the melody, chords and bass are added up into one wave. Every wave shows the same 10 milliseconds, so a higher note is a tighter wave. The waves are read from the sound as it renders, and the code from the source. 40 seconds, the theme twice |
| `2026-12-10-lonely.sh` | Ginger sleeps all day alone on a rainy Dock, to the theme slowed to 80 bpm in F minor on piano and strings. The colour is drained, rain runs down the screen and a small cloud rains on him. He wakes, mopes with sad eyes and cries, then the Critters icon bounces and a calico bursts out of it on the drop. The colour and the chiptune theme come back, they play, and they both fall asleep. The sad part has Georgia subtitles and the pixel captions take over on the drop. Needs the VSCO 2 Community Edition samples in `~/oss/VSCO-2-CE`, or the folder in `VSCO_SAMPLES` |
| `2026-12-10-catman.sh` | A short film. Ginger stalks the calico while she sleeps in the only warm light on a dark, rainy Dock. As his paw comes down, Catman, the black cat in a slate blue mask with tall ears and a cape, tackles him. They fight behind her, ginger runs, and Catman stands guard, then slips away before she rolls over. She never wakes. Black bars throughout, lightning, and a cat signal at the end. The score is recorded instruments: a drone that never changes chord, a sour music box playing the theme, and the theme's missing last note as the tackle. 8-bit sounds are only for the jokes. 70 seconds, with a hard cut back to the start. Needs the VSCO 2 Community Edition samples in `~/oss/VSCO-2-CE`, or the folder in `VSCO_SAMPLES` |
| `2026-12-10-band.sh` | Did you know you can get free instrument samples? Ginger jams on the Dock to the theme played by a band of recorded instruments. Each of the band's 13 instruments lands in a pile round him as it starts to play: bass drum, snare and tambourine, then double bass, marimba, triangle, piano, xylophone, violin, trumpet, a harp in the hush, a crash cymbal on the drop and a French horn in the turnaround. He bops, kneads, plays air drums, leaps on the drop and swats the horn stabs. On the last snare fill every instrument flies off, and the bass drum lands again on frame 0. Needs the VSCO 2 Community Edition samples in `~/oss/VSCO-2-CE`, or the folder in `VSCO_SAMPLES` |
| `2026-12-11-phase.sh` | My cat is going through a phase. Ginger and his sister, the calico, play the theme as pop punk on the Dock, she on drums and he on guitar. The band stops, he leaps, and on the chorus drop he lands emo, with a side fringe, eyeliner and stage lights, while she gives him a flat look. It loops every 16 seconds, back to tidy ginger on the crash. Needs the sample libraries listed in `sound/rock.swift` in `~/oss`, or the folder in `ROCK_SAMPLES` |
| `2026-12-11-christmas.sh` | The calico finds out the Christmas tree's baubles are in tune, and plays the theme's Christmas special on them, swatting the baubles on her side. On bar 5 the band fills out and the lights chase, on bar 8's wistful minor iv she looks up at the glowing star, and in bar 10 she leaps for the tree, landing the first note of the loop on frame 0. The captions narrate it like a Christmas TV special. 20 seconds. Needs the VSCO 2 Community Edition samples in `~/oss/VSCO-2-CE`, or the folder in `VSCO_SAMPLES` |
| `2026-12-14-timber.sh` | The Christmas video remade as a disaster film. It opens on a one-second flash-forward to the fall, then cuts back to the start of the story. Ginger, in a Santa hat, climbs the tree for the star while his sister, in antlers, plays its baubles. He grabs the star, the tree tips on the drop and falls across the Dock in slow motion, and every bauble rings a note as it lands. She swats it once, it springs back up with him on it, and the loop cuts back to the flash-forward. Plays the Christmas special with a hush before the drop. 20 seconds. Needs the VSCO 2 Community Edition samples in `~/oss/VSCO-2-CE`, or the folder in `VSCO_SAMPLES` |
| `2026-12-14-typing.sh` | Ginger's best friend lives on another Mac. He sits by the Messages icon in the rain, texts "u up", gets bored, watches her typing dots come and go, texts "I'm bored", is left on read and cries himself to sleep. On the drop the calico bursts out of the Messages icon and lands on him, which wakes him. They play, he dozes off, she says "brb" and dives back in, and he is waiting again on frame 0. Uses the lonely video's sad music, film look and sprites. 20 seconds. Needs the VSCO 2 Community Edition samples in `~/oss/VSCO-2-CE`, or the folder in `VSCO_SAMPLES` |
| `2026-12-16-dino.sh` | Ginger stomps on the Dock in a dinosaur onesie and mouths every word of the sound, 2 dinosaurs, a loud rawr and 2 quiet ones, captioned as he says them, while the calico watches him, rolls her eyes and stays fed up. Cut to a TikTok sound, "original sound - M.I.A" from @luckywishes_, which is added in TikTok's editor at post time, so the video's audio is only our sound effects: a boom on each stomp, whooshes into the close-ups and her sigh. Every cue is a frame measured from that sound. 251 frames at 30 fps, 8.37 seconds, one pass of the sound |
| `2026-12-17-glitch.sh` | Ginger breaks the simulation. It opens on a flash-forward into falling green code, then rewinds to the start of the story. A black cat crosses the Dock twice, the same way both times, and ginger swats it. It shatters, and the screen turns into code. He swats the falling characters, finds his paws turning to code, leaps clear of a column of it in slow motion, and on the drop taps a glowing kanji for cat, which snaps the desktop back. He looks at the camera and squints. One column of the rain hides the sentence "I SEE YOU THERE" |
| `2026-12-18-pixels.sh` | What the pixel cat is made of. The camera pushes in until one orange pixel is left in the dark, the pixel splits into its red, green and blue lights, which light one at a time. The camera pulls back while the row fills out from the pixel, then the other rows fill in one up and one down. On the drop a pixel heart falls in as his nose, and the count comes up: 464 squares |
| `2026-12-19-tuneup.sh` | Benjie jams in headphones to the theme, then a rewind shows this morning, when the old, louder theme blared: his ears go flat, the volume overlay sits at full, and he hisses until the music dies. The theme mixer window brings back the new drums, bass, chords and tune one click at a time, and the drop puts him back to jamming |
| `2026-12-20-hunt.sh` | The cursor video's premise, remade. Ginger has hunted the cursor for 19 days and caught nothing. It dodges swats from 4 angles, shakes itself huge to taunt him, dodges his ambush from behind the Trash, and leaves him face down in the Dock. He turns to the cursor and narrows his eyes while the colour drains and the bars slide in, then a western standoff cuts faster and faster between them, closer on his eyes each time until the bars leave only a strip of them, and he leaps in slow motion in the hush. He catches the cursor on the drop, it turns into the spinning beach ball in his paws, and the Mac freezes with the Force Quit window up, listing him as not responding. The arrow escapes, clicks Force Quit on him, and he relaunches into frame 0's swat |
| `2026-12-12-planet.sh` | Desktop Planet, a nature documentary played straight. Ginger sleeps on the Dock through a time-lapse, ignores the cursor ("Wrong mouse."), and wakes to the brown mouse that lives in a hole at the end of the Dock. He migrates 40 points into some pixel grass, wiggles, pounces, and chases it back to its hole, where he misses it by one pixel at the door. He goes back to sleep as the desktop turns to Dark Mode, with the mouse's eyes in its hole, which is where it starts. Georgia subtitles between black bars, 2 species cards, a migration map, slow motion and a skid replayed twice. The score is recorded strings, brass and timpani over the theme's chiptune, with a cello alone on cue. 100 seconds. Needs the VSCO 2 Community Edition samples in `~/oss/VSCO-2-CE`, or the folder in `VSCO_SAMPLES` |
| `2026-12-17-crt.sh` | Why pixel art looks too sharp now. It opens on ginger split down the middle, crisp squares on one side and a CRT on the other, then cuts to him on the Dock and zooms into his face. A TV's beam paints the squares over as glowing lines, then the red, green and blue stripes snap on as the camera pushes into his eye. A curved TV picture switches on with him filling it, and on the drop the camera pushes through the glass into him. The CRT is simulated in the file, in linear light, with the glow pushed past a real TV's. The CRT side draws his eyes from a copy with shaded corners, `tools/video/crt/cat-eyes-open-middle-middle-crt.png`, so the glow rounds them. 20 seconds |
| `2026-12-15-knock.sh` | Ginger knocks the apps off a Dock of the Mac's default apps, and the cursor keeps putting them back. He knocks off 2 more before it can react, then, after a warning, lifts his paw very slowly and takes 2 at once. The cursor dangles a ball of yarn and throws it on the drop. He plays with it while the cursor fixes the Dock, then bats it away, walks back and knocks Maps off again |
| `2026-12-15-teardown.sh` | How the videos are made, in 60 seconds, shown on the knock video as it plays 3 times. The first pass shows the parts: the desktop screenshot, the Dock icons taken from the Mac, and the app's own cat sprites, blown up without smoothing, with the walk's 4 frames, the eyes as a separate layer, recoloured coats and flipping. The second shows the picture: the frames as a flipbook, a frame's 4 layers lifting apart, the camera as a box on the whole desktop, the yarn's path plotted a dot a frame, and filters. The third shows the timing: the cues on the beat grid, each cue's sound, the theme as a piano roll, and 4 transitions |
| `2026-12-25-handsome.sh` | Benjie answers an advert for someone tall, dark and handsome, cut to a TikTok sound that is added in TikTok's editor. He is under 40 pixels tall, Catman turns up for "dark" and gets shoved out, and he ends asleep on an email. Sound effects only |
| `2026-12-26-silent.sh` | The Tiny Train, a 27.5-second sepia silent film with title cards and a live piano. The mouse ties the calico to the track and sends a runaway train at her, which turns out to be tiny, and Benjie takes the credit. It needs the VSCO 2 samples, and its plan is in `plans/silent.md` |
| `2026-12-27-duel.sh` | The play fight video, remade as a kung fu film. The calico slaps ginger off the router, the one warm spot on the Dock, and they duel for it by moonlight. She floats over his head across the moon and knocks him into the Trash, he climbs out with paper on his head, and they charge in shots that get shorter and closer. Their paws meet on the drop, and the shockwave throws them apart and makes the Dock's icons jump. Then it smash cuts to what is really on the screen: 2 tiny cats, one soft pat and someone working. He sits on the router, and her paw goes up for frame 0. 20 seconds |
| `2026-12-27-letmeout.sh` | Benjie wants to go Outside. He paws at a glass door on the Dock and yowls, and each yowl is a permission dialog with a wooden bonk, faster and faster until they bury the cursor. It clicks Allow and slides the door open, and golden pixel light and a chiptune fanfare pour out. He walks up, stares at the viewer, and wanders off on the drop. The cursor shuts the door, and he runs back to ask again on frame 0. No captions. 20 seconds |
| `2026-12-27-huss.sh` | A man tries to give Benjie away. The cursor fills in a "Free cat" listing, and Benjie spoils the photo, brings the window down, walks into the edge of the screen, ignores his food and bites through the charger, so the Mac dies just after Post is clicked. Cut to a TikTok sound that is added at post time, so the file has only quiet sound effects. No captions. 441 frames at 30 frames a second, 14.7 seconds |
| `2026-12-28-anvil.sh` | "follow me or the cat gets it". The cursor is a pair of scissors, and Benjie is under an anvil on a rope, in the dark, to the theme played as a threat. He is too daft to notice. He bounces off the edge of the screen onto the rope, climbs it, bats the scissors shut himself, rides the anvil down onto the Dock and has a wash on it. It ends rather than loops. 16.8 seconds |
| `2026-12-29-wannasee.sh` | "my cat got a makeover, wanna see?". Spotlights build on Benjie's silhouette, then the lights come up on an old photo of him. The new Benjie runs in late, knocks it off the screen, gets one glorious close-up and has a wash. It ends on his goofy face rather than looping. 17.6 seconds Its sprites are now wrong if you render it again: see the warning above |
| `2026-12-30-newyear.sh` | "my cat is done with 2026". Benjie bats the 6 off a giant 2026, so the countdown ends and nothing happens. Hazel pushes in a 7, and the firework is his own laughing face. 14 seconds long |

| File | What it does |
|---|---|
| `<date>-<video>.swift` | One video: the moments its picture and sound share, its scenes and captions (built with `-D PICTURE`), and its sound effects (built with `-D SOUND`) |
| `picture/main.swift` | Reads the arguments and writes every frame of the chosen video to standard output |
| `picture/frame.swift` | Draws one frame from a video's scene: the desktop and the scene's world through its camera, then the vignette, the flash and the captions |
| `picture/shot.swift` | A shot, which is everything in one frame: the main cat, the cursor, the camera, and a list of layers at depths |
| `picture/layers.swift` | The layers any video can add to a shot: pops, click ripples, speed lines, dust, confetti, glints, glows, puffs and the cursor |
| `picture/cat.swift` | The cats' coats and poses, and drawing a cat as the app does |
| `picture/motion.swift` | How things move over time: easing, ramps, keyframes, clips, hops, beat punches, shake, flashes, throws, wobbles, bounces and timelines, in which each step starts from where the last one left off |
| `picture/sprites.swift` | Loads sprites from the app's asset catalog or a video's stages folder, and draws them as pixel art |
| `picture/settings.swift` | The frame size, the desktop's scale, the Dock positions and the accent colours |
| `picture/captions.swift` | The pixel captions: a pixel font in a pixel dialogue box. Each line drops in on the beat, the highlighted words stamp in last, and the video's hits knock the caption. New videos use them by default, starting with the yarn video. The cursor, coats, sphynx and music videos keep the plain white boxes at the end of the file |
| `picture/film.swift` | Films a shot the way a camera would, with depth of field, a colour grade, bloom and grain, for a scene that sets a `Look`. Also the black bars |
| `picture/old-film.swift` | A worn silent film: sepia, grain, flicker, scratches and a weave, on a strip across the frame |
| `picture/rain.swift` | Rain on a window or past the lens, which loops with no jump at any length |
| `picture/dock.swift` | A Dock drawn from scratch with 12 of the Mac's default apps, a divider and the Trash, on frosted glass. Gaps close when an app leaves, as macOS does. It covers the screenshot's own Dock, for videos that need more icons. Also cuts single icons out of the screenshot's Dock, to hop, squash or tip |
| `picture/mac.swift` | Parts of macOS drawn from scratch: text in the system font, a small window for a video to draw in, and the dialog an app asks permission with |
| `sound/main.swift` | Writes the music and a video's sound effects as numbers, sample by sample, with one file for each instrument |
| `sound/orchestra.swift` | Plays recorded instruments from sample libraries, VSCO 2 Community Edition by default, at any pitch, and puts them in a hall with a reverb |
| `sound/band.swift` | The theme played by a pop band of recorded instruments, with the same notes, form, hush and drop as the chiptune, so any video can use it |
| `sound/rock.swift` | The theme played as pop punk at 180 bpm on drums, bass and distorted guitars from free sample libraries in `~/oss`, or the folder in `ROCK_SAMPLES`. It loops in 12 bars, 16 seconds, starting with 2 bars of drums alone. The phase video plays it |
| `sound/christmas.swift` | The theme's Christmas special: the same tune with held phrase ends and Christmas chords, lightly swung, on glockenspiel, piano, sleigh bells and orchestra. A 20-second loop, which the Christmas video plays |
| `christmas-music.sh` | Makes the Christmas special on its own, as a WAV and an MP4 over a still of the desktop, in `build/video/christmas` |
| `stages/main.py` | Draws the cat part way to a Sphynx, for the Sphynx video's clues. These sprites are only for the video, so they stay out of the app's asset catalog |
| `stages/install.py` | Draws the ginger cat held up by the scruff, for the install video's carry. Only for the video, like `stages/main.py` |
| `stages/glowup.py` | Draws the old sleeping pose, kept from before the curled-up pose replaced it, and the new pose part built, for the glowup video. Only for the video, like `stages/main.py` |
| `stages/replay.py` | Draws the old swat, from the art script as it was before the swat was redrawn, for the replay video. Reads the old script from git. Only for the video, like `stages/main.py` |
| `stages/blowup.py` | Draws the heart eyes, the bike pump and the phone for the blowup video. Only for the video, like `stages/main.py` |
| `stages/tuneup.py` | Draws the ginger cat sitting with his ears flat back, for the tuneup video. Only for the video, like `stages/main.py` |
| `stages/door.py` | Draws the door for the made video, from shut to wide open, with a clear doorway for the code. Only for the video, like `stages/main.py` |
| `stages/lonely.py` | Draws the sad eyes, the frown, ginger lying awake and the rain cloud for the lonely video. Only for the video, like `stages/main.py` |
| `stages/band.py` | Draws the band's 13 instruments for the band video, from the bass drum to the French horn. Only for the video, like `stages/main.py` |
| `stages/phase.py` | Draws the calico's drum kit, ginger's guitar and his emo fringe for the phase video. Only for the video, like `stages/main.py` |
| `stages/christmas.py` | Draws the Christmas tree, its baubles and its star for the Christmas video. Only for the video, like `stages/main.py` |
| `stages/timber.py` | Draws the tall Christmas tree ginger climbs, its baubles and star, his Santa hat and the calico's antlers for the timber video. Only for the video, like `stages/main.py` |
| `stages/typing.py` | Draws ginger flopped flat on the Dock and the calico diving head first for the typing video. Only for the video, like `stages/main.py` |
| `stages/dino.py` | Draws ginger's sit and knead frames in the dinosaur onesie for the dino video. Only for the video, like `stages/main.py` |
| `stages/handsome.py` | Draws Benjie's sunglasses, and his head and body as separate pieces so his whole head can tilt. Only for the video, like `stages/main.py` |
| `stages/silent.py` | Draws the silent film's cast and every pose they strike, and the tiny train. Only for the video, like `stages/main.py` |
| `stages/duel.py` | Draws the router, with its lights blinking or red, and a ball of paper from the Trash for the duel video. Only for the video, like `stages/main.py` |
| `stages/anvil.py` | Draws the anvil, the loose end of its rope, and ginger leaping, climbing, swatting, falling and washing, with the poses in between so he is smooth at 60 frames a second. Only for the video, like `stages/main.py` |
| `stages/wannasee.py` | Draws Benjie with his biggest, shiniest eyes for the close-up, and copies his goofy faces and the old Benjie for the photo. Only for the video, like `stages/main.py` |
| `stages/newyear.py` | Draws Benjie's head laughing and between laughs, which the New Year video's firework is made of. Only for the video, like `stages/main.py` |
| `stages/planet.py` | Draws the pixel grass, ginger low in the grass with his ears flattening, the wiggle, a gallop, a skid and the eye close-ups for the planet video. Reuses the catman video's prowl and eyes. The mouse is the app's own. Only for the video, like `stages/main.py` |
| `stages/dock-icons.swift` | Writes the icons for `picture/dock.swift` from the apps on this Mac. They are Apple's, so they go in the build folder and are never committed |
| `morph/track.swift` | Finds how the phone saw the screen in each frame of the morph video's footage, from the cat, the cursor, the Dock icons and the bottom edge of the screen |
| `morph/take.jsonl` | The log of the take the morph video's footage shows, from `scripts/film.sh` |
| `shared.swift` | What the picture and sound of every video share: the list of videos, their lengths, and the shape and notes of the music, including the Christmas special's chords |
| `lib.sh` | The steps every video's script shares: builds the sound, mixes it and sets its loudness, then draws the picture and puts it together with its sound |
| `old-cats/` | The ginger and calico cats' images, and the app icon, as they were before 28 December 2026, only for rendering the videos made with them again. Do not use them in a new video |
| `opening.sh` | Puts the first 3 seconds of one or more videos on a sheet, a row each, to judge an opening. Get one without making the whole video by passing `--opening` to its script |
| `sheet.sh` | Makes a contact sheet of a finished video, a frame every third of a second, with the areas TikTok's buttons and text cover shaded red, to check nothing important sits under them |
| `keyboard.sh` | Puts the cat onto the keys of a real MacBook in a photo or phone video. Builds `keyboard/` and moves the frames in and out with ffmpeg |
| `keyboard/` | Finds the keyboard from its key labels, follows the camera through a video, and draws the cat lit by the room, with a shadow from the screen's light |

The dangle video swings the cat with the app's own physics: its script compiles `Kitty/Engine/Dangle.swift` into the picture.

To film the real app with a phone, run `scripts/film.sh`. It builds a debug Kitty and sits the cat at the right end of the Dock, by the Trash. The cat stays still through a countdown, so you can line the phone up, then plays a scripted take: the script moves the cursor, the cat's random choices are fixed, and it does not walk off, so every take plays the same. Each take leaves a log of every pose in `build/film`, so a video can draw the take exactly as it was filmed. The film mode is in `Kitty/App/FilmTake.swift` and is left out of release builds.

The morph video is made from one such take. Its script takes the phone's footage and a screenshot of the filming Mac's whole screen with the Dock hidden, so the render draws the same wallpaper. Neither file is in the repo:

```bash
tools/video/2026-12-05-morph.sh ~/Desktop/IMG_1056.mov ~/Desktop/screenshot.png
```

The play fight video opens on a photo of the real cats, which is not in the repo either. Its script takes the photo's path:

```bash
tools/video/2026-12-08-playfight.sh ~/Desktop/kitty-photos/ginger-and-calico.webp
```

To put the cat onto the keys of a real MacBook, in a photo or a phone video, run `tools/video/keyboard.sh`. It finds the keyboard by reading its key labels, so the shot can be from any angle, and it follows a moving camera from frame to frame. The cat leans back like the screen, as if he hopped out of it, and takes his light and colours from the room. It writes the result to `build/keyboard`, with a check image that shows the keys it found:

```bash
tools/video/keyboard.sh ~/Desktop/keyboard.jpg
tools/video/keyboard.sh ~/Desktop/keyboard.mov --pose sit --at 8.25,2.6
```

Run it with `--help` for the options: where the cat stands, his size, pose and coat, and the lens when the keys cannot show it. The key labels must be readable in the first frame.

The install video draws the app's real icon, as it was before Benjie was redrawn. Its script renders `tools/video/old-cats/AppIcon.icon` to an image with `ictool`, which comes with Xcode's Icon Composer, so it needs Xcode.

The desktop is `tools/video/desktop.webp`, a Retina screenshot of the bottom-left of a desktop with the Dock in view. Every posted video uses it. The Dock positions in `tools/video/picture/settings.swift`, and the icon positions in `InstallDock` in the install video's file, are measured from it, so a different screenshot needs them measured again.

```bash
tools/video/2026-12-02-yarn.sh
```

To use a different screenshot, pass its path as the first argument.

This writes the video to `build/video`: `kitty-tiktok.mp4` for the cursor video, and `kitty-tiktok-<video>.mp4` for the others, such as `kitty-tiktok-yarn.mp4`. It has a copy ending in `-no-music` with only the sound effects, for adding a sound in the TikTok app. The music video has no sound effects, so it has no such copy.

To work on the music without drawing the picture, make only the sound. It needs no screenshot and takes a few seconds:

```bash
tools/video/2026-12-02-yarn.sh --sound
```

This writes the mix to `build/video/mix-yarn-norm.wav` (`mix-norm.wav` for the cursor video), and each instrument and the video's sound effects on their own to `build/video/parts`.

To compare other drums, basslines, chords or melody sounds for the theme, run the theme mixer. It writes every variation in `tools/video/mixer/variations.swift`, then serves a page at <http://127.0.0.1:8765> that loops them all in sync, so you can switch parts while it plays:

```bash
tools/video/theme-mixer.sh
```

## Licence

The code is under the MIT licence. See [LICENSE](LICENSE). That includes every script that makes art, video or sound.

What the scripts in `tools/art`, `tools/video` and `tools/composer` make is under the [Creative Commons Attribution 4.0 licence](https://creativecommons.org/licenses/by/4.0/) (CC BY 4.0). That covers:

- the sprites in `Kitty/Assets.xcassets`
- the app icon in `Kitty/AppIcon.icon`
- `docs/kitty.png`
- the rendered videos and audio, which the video scripts write to `build/video`

You can use them for anything, including commercial work, as long as you give credit. For example: "Cat art by Leslie Hoare, from github.com/lesleh/Kitty, CC BY 4.0".

Neither licence covers other people's work:

- `tools/video/desktop.webp`: its wallpaper and Dock icons belong to Apple. Where a video shows them, CC BY covers the rest of the video, not them.
- the Hazel portrait tribute videos that `tools/tribute` makes: the portrait in them is a commission by another artist and belongs to them, so those videos are not under CC BY.
