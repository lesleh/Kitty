# Props, characters and set pieces

## Heart bar

A pixel progress bar topped by a heart, stuck at one pixel, wobbling when patted, filling on the drop, then draining.

![Blowup at 0.1 s: the first pat](heart-bar.jpg)

- Where: `2026-12-07-blowup.swift:181` `drawHeartBar`, `:93` `blowupFill`, `:266` `barWobble`, `:274` `withBar`
- Used in: blowup throughout
- Status: tied to blowup
- To share: `drawHeartBar` is nearly generic; the fill curve is blowup's

## Prop that tips about a pivot

A tree leans more with each climb, rocks, falls flat and springs back with an overshoot, carrying the cat and its ornaments with it.

![Timber at 14.5 s: the tree tipping](tree-tip.jpg)

- Where: `2026-12-14-timber.swift:107` `onTree`, `:125` `timberAngle`, `:106` `timberKeys`, `:116` `timberFall`
- Used in: timber throughout
- Status: tied to timber
- To share: `onTree` needs a pivot parameter; `timberKeys` repeats the shared `path` and `Key`

## Ball of yarn with physics

A pixel yarn ball is lobbed, bounces off the screen edge, rolls with turning threads, and can be dangled by the cursor; its bounces set off the sounds.

![Yarn at 0.8 s: the ball after the first lob](yarn-ball.jpg)

- Where: `2026-12-02-yarn.swift:52` `YarnPhysics`, `:64` `YarnBall`, `:161` `flyYarn`, `:233` `drawYarn`, `:269` `eyes(onBall:)`
- Used in: yarn throughout
- Status: tied to yarn
- To share: `flyYarn` needs its controls and length passed in

## Mouse and its hole

A pixel mouse runs, sits up, trembles and runs over the cat, clipped as it enters a hole that irises shut.

![Mouse at 12.1 s: the mouse running over the cat](mouse-hole.jpg)

- Where: `2026-12-04-mouse.swift:200` `MouseDrawing`, `:209` `running`, `:214` `frozen`, `:281` `holeFrame`, `:289` `drawMouse`, `:302` `drawHole`
- Used in: mouse throughout; panic borrows the mouse; silent has its own top-hatted mouse, in 'Silent film costumes'
- Status: tied to mouse, borrowed by panic
- To share: `drawMouse` and `running` are generic; the hole reads mouse's cues

## Door that swings and slams

A pixel wooden door stands on the Dock with code in the doorway and green light spilling out; it swings, slams and creaks.

![Made at 1.2 s: the door open on the code](door.jpg)

- Where: `stages/door.py:35` `door`; `2026-12-09-made.swift:123` `madeDoorKeys`, `:132` `madeDoorOpening`, `:332` `drawSpill`, `:314` `drawDoorwayCode`, `:367` `madeDoorShot`
- Used in: made at 0.5, 1.5, 2.5, 34 and 38.5 s
- Status: tied to made
- To share: `door.py` is standalone; the spill and doorway use made's spots

## Giant eye close-up

One huge eye fills the frame, blinks and narrows, with the sleeping calico reflected in the pupil.

![Catman at 1 s: the eye](eye-closeup.jpg)

- Where: `2026-12-10-catman.swift:689` `catmanEyeShot`, `:717` `catmanReflection`; `stages/catman.py:618` `draw_eye`, `:593` `fur`
- Used in: catman at 0 to 3 s and 26 to 30 s
- Status: tied to catman
- To share: the eye generator takes openness and pupil, but only for ginger and calico

## Fight behind a sleeping cat

The sleeper stays sharp in front while behind her, out of focus, a cartoon dust cloud with limbs jolts at random.

![Catman at 41.8 s: the fight behind her](fight-behind.jpg)

- Where: `2026-12-10-catman.swift:1057` `catmanFightShot`; `stages/catman.py:517` `fight`
- Used in: catman at 38 to 45 s
- Status: tied to catman
- To share: the cloud sprite could take any 2 cats; the shot needs the night renderer

## Signal in the sky and a big title

A beam throws a glowing circle with a silhouette onto the clouds, then a huge outlined pixel title slams in with an overshoot.

![Catman at 64.2 s: the title](cat-signal.jpg)

- Where: `2026-12-10-catman.swift:1284` `catmanSignalShot`, `:1323` `catmanDrawSignal`, `:1358` `catmanTitle`, `:1384` `catmanNapLine`; `stages/catman.py:788` `signal`
- Used in: catman at 57 to 70 s
- Status: tied to catman
- To share: `catmanTitle` is a reusable big outlined title given text and a position

## Exclamation pop

A pixel "!" pops over a cat that wakes with a start.

![Typing at 14.6 s: the "!" as she drops onto him](surprise-pop.jpg)

- Where: `2026-12-14-typing.swift:283` `TypingSurprise`
- Used in: typing at 14.5 s
- Status: tied to typing
- To share: the position is fixed; make it a parameter

## Real photo with pixel Zs

A photo of the real cats fills the frame with a slow push-in, and the app's pixel Zs rise from each real head. No grab: the photo is not in the repo.

- Where: `2026-12-08-playfight.swift:72` `PlayfightPhoto`, with `drawZs` at `:113`
- Used in: playfight at 0 to 4 s and 19 to 20 s
- Status: tied to playfight
- To share: `drawZs` is generic apart from 2 sprite names; the photo, its focus point and the wall stretch must become parameters

## Phone footage that flattens into the render

Phone footage of the real Mac warps to straight-on while it cross-fades into the same take, rendered. No grab: the footage is not in the repo.

- Where: `2026-12-05-morph.swift:392` `drawMorphFootage`, `:133` to `:187` the homography maths, `:192` `Pixels`; `morph/track.swift`
- Used in: morph at 2 to 2.5 s and 18.5 to 19 s
- Status: tied to morph
- To share: a large job tied to one filmed take; the homography maths is generic

## Cat on a real keyboard

The cat stands on the keys of a real MacBook in a photo or phone video, lit by the room and leaning like the screen, as if he hopped out of it. It finds the keyboard by reading its key labels, so it works from any camera position, and it follows a moving camera frame by frame. No grab: the photos are not in the repo.

- Where: `keyboard.sh` and `keyboard/`: `calibrate.swift` reads the labels, `track.swift` follows the camera, `geometry.swift` holds the camera and the card the cat is drawn on, `render.swift` the light and shadows, `act.swift` the app's pat, jump and pounce on the beat; `sound/keyboard.swift` scores a clip with the theme and the act's `pounce` and `pop` effects, from the cues the render writes
- Used in: no posted video yet
- Status: shared, a standalone tool; a video's script can run it on its footage and use the output as a background
- To share: already shared; it draws one cat, so a video with several needs `draw` called once for each

## Sliding glass door to a garden

A window stands on the Dock like a patio door, with a chunky pixel garden behind a pane that the cursor drags open by its handle.

![Letmeout at 9.5 s: the door pulled open](sliding-door.jpg)

- Where: `2026-12-27-letmeout.swift:106` `drawOutside`, `:101` `outsideHandle`, `:85` `drawGarden` with `gardenRows` and `gardenColours`
- Used in: letmeout throughout; it opens at 9 to 9.45 s and shuts at 17.9 to 18.5 s
- Status: tied to letmeout
- To share: `drawOutside` works from any video, but always at `outsideWindow`. Pass in the window, and the rows for what is behind the glass. The garden is 26 by 31 pixels

## Terrible photo

A photo of a cat mid-yell: blurred, tipped over, half out of the frame, with each eye looking somewhere else. The cursor lines it up with a camera's corner marks first.

![Huss at 3 s: the photo](bad-photo.jpg)

- Where: `2026-12-27-huss.swift:155` `hussPhoto`, `:432` `hussPhotoShot`; the corner marks are `:413` `drawViewfinder`
- Used in: huss, the marks at 0.2 to 2.5 s and the photo at 2.5 to 4 s, then in the listing
- Status: tied to huss; `drawViewfinder` is ready to call
- To share: pass in the coat, the pose, the angle and the way it blurs

## Bowl of cat food

A red pixel bowl with a heart on it, heaped with food.

![Huss at 10 s: he is not going to eat it](food-bowl.jpg)

- Where: `2026-12-27-huss.swift:295` `drawHussBowl`
- Used in: huss at 9.2 to 10.8 s
- Status: tied to huss, but ready to call: it takes the bowl's middle, and stands on the Dock
- To share: move it to `picture/layers.swift`

## Scissors cursor

The cursor as a pair of scissors, smooth and black with a white edge like the Mac's arrow, with blades that open and shut.

![Anvil at 5.1 s: the second cut, about to close](scissors-cursor.jpg)

- Where: `picture/layers.swift:109` `drawScissors`; `drawCursor`, above it, takes a `scale` to match the arrow to them
- Used in: anvil from 0 to 11.7 s, when they pop back into the arrow
- Status: shared in `picture/layers.swift`
- To share: already shared. Pass the pivot, how far open the blades are and how long they are. A paw that shuts them has to be drawn after them

## Anvil on a rope

A pixel anvil hangs from a rope that nicks, sags, swings and snaps. The top end whips away and the loose end flops over the anvil once it lands.

![Anvil at 11.65 s: down, with him on it](anvil-landed.jpg)

- Where: `stages/anvil.py` `anvil`, `loose`; `2026-12-28-anvil.swift:376` `ropeRows`, `2026-12-28-anvil.swift:389` `drawRope`, `2026-12-28-anvil.swift:139` `anvilNotch`, `2026-12-28-anvil.swift:497` `drawAnvilAndRope`
- Used in: anvil, all of it: nicked at 2 s, cut at 10.1 s, down at 11.1 s
- Status: tied to anvil
- To share: `ropeRows` and `drawRope` need only their column passed in, which is fixed at 56. The rest reads `AnvilCue`

## Giant pixel number

A solid pixel number as tall as 4 cats, with a lit top and a shaded side, big enough for a cat to stand on. It can be white or gold, and lean about its bottom right corner.

![Newyear at 0.3 s: he bats the 6 off a giant 2026](giant-number.jpg)

- Where: `2026-12-30-newyear.swift:63` `YearNumber`, with `YearNumber.draw`; `:132` `newYearLean` rocks it a notch for each shove, then tips it over
- Used in: newyear, all the way through
- Status: tied to newyear, but `YearNumber.draw` reads no cues, so any video can call it
- To share: `YearNumber.all` holds only 0, 1, 2, 3, 4, 6 and 7, so add the characters you need; they come from `titleGlyphs`
