# The camera

Shot sizes, angles, moves, focus and composition, and what changes in a vertical frame. Citation keys are in [sources.md](sources.md).

## Framings have no fixed meaning

- A low angle does not always mean power, and a tilted frame does not always mean disorder. Meaning comes from context: low angles on Kane suggest power through most of 'Citizen Kane', but the lowest ones isolate him in defeat [film-art, p. 190]. Pick a framing for what it does at that moment, not from a lookup table.
- Mackendrick's "invisible witness": before each shot, ask what the viewer needs to see now, and frame exactly that. A cut works when it answers a curiosity the last shot raised, or when it surprises. Each shot should pull towards the next [mackendrick].
- Mascelli starts every setup with one question: what is the best viewpoint, and how much area should it show? A camera move asks the question again [mascelli].

## Shot sizes

Shot size is how big the subject is in the frame, not how far away the camera is [film-art, p. 190].

| Size | What it shows | What it is for |
|---|---|---|
| Extreme wide | the subject tiny or lost | setting and geography [film-art, p. 189]. A small figure in a big space reads as vulnerable or alone [nfs-isolation] |
| Wide | the subject visible, the setting dominant | who is there and where. Use it to re-establish after a big move [mascelli] |
| Medium | the subject from the middle up | gesture and expression start to read [film-art, p. 189]. Mascelli says it carries most of the story [mascelli] |
| Close-up | the head, or an object | feeling. A wide shot says what is happening, and a close-up says what a character feels [nfs-closeups] |
| Extreme close-up | part of a face or an object | strong emphasis on one detail [film-art, p. 189] |

- An establishing shot gives an overview. It can be a still wide shot, a move, or a series of closer shots that build the place up [wiki-shot].
- The usual pattern: a wide shot to establish, medium shots to introduce, close-ups on each subject. Pull back to a wide shot when the viewer could lose their bearings [mascelli].
- A cut-in moves closer to something already seen. A cutaway shows something elsewhere, such as a reaction [mascelli] [nfs-closeups].
- An insert fills the screen with a detail [mascelli].
- Change both size and angle between 2 shots, or the cut reads as a jump cut [mascelli]. This matches Murch on cuts that jar, in [editing.md](editing.md).
- Magnification makes motion look faster, so slow small actions down in a big close-up. Keep close-up backgrounds plain [mascelli].

In the renderer: `Camera.zoom` sets the size. In the default 1080 by 1920 frame, a zoom of about 1 shows the whole Dock, and the existing videos use about 2.3 to 3 for a close-up on the cat [inference].

## Angles

- Eye level has the least distortion. Close-ups usually sit at the subject's eye level [mascelli].
- A high angle makes the subject smaller and can make them seem weak [mascelli] [wiki-high-angle].
- A low angle adds dominance or awe, and can read as strong, threatening or imposing [mascelli] [wiki-low-angle].
- A Dutch angle, with the frame tilted, gives unease or disorder [wiki-dutch]. Used too often it becomes a tic: Roger Ebert said the director of 'Battlefield Earth' had "not learned why" directors tilt the camera [wiki-dutch]. A tilt can also make effort look dynamic [film-art, p. 190].
- An objective camera is an unseen observer. A subjective camera stands in for a character. Any shot becomes a point-of-view shot when it follows a shot of a character looking offscreen. A long subjective stretch tires the viewer [mascelli].

The renderer has no true camera angle, because the scene is flat. A low or high angle has to come from where the cat sits in the frame and how big it is, and a tilt from rotating the frame [inference].

## Moving the camera

Why the camera moves:

- A motivated move follows action on screen, such as a character walking [schrader] [libretexts-moving].
- Paul Schrader adds 2 kinds of unmotivated move. A logical one moves in to show what the viewer needs, such as a gesture or a feeling rising. An illogical one gives the storyteller's own view [schrader].
- Usually, make the frame move because something in it moves [film-art, p. 200].
- Reframing is a small move that rebalances the frame as a figure moves. Viewers rarely notice it, because the figure motivates it [film-art, p. 200].
- A move that ignores the figures can show a clue, a comment or a threat. It makes the camera seem to know more than the characters [film-art, p. 200].
- An unmotivated move reminds the viewer they are watching a film. Use one on purpose or not at all [libretexts-moving] [nfs-motivation].

What each move does:

- Moving in leaves space out, and moving back shows space that was offscreen [film-art, p. 200].
- A move makes time as well as space. A slow push in on a detail delays the payoff and builds suspense. A sudden pull back surprises. A pan that drifts off the main character makes the viewer wonder why, and the reveal answers them [film-art, p. 202].
- A slow push in gives closeness or weight, as in a confession. It works because it is too slow to notice [premiumbeat-moves].
- A slow pull out reveals the character in their surroundings [premiumbeat-moves].
- A pan or tilt reorients the viewer and builds anticipation [libretexts-moving].
- A crane up and away can make a character small and powerless [libretexts-moving].
- A whip pan gives energy, urgency or a comic beat. It also works as a wipe between places or times. Used too often it becomes a gimmick [cined-whip].
- A dolly zoom keeps the subject the same size while the background stretches or squeezes. It means vertigo, a sudden realisation or dread, as in 'Vertigo' and 'Jaws' [wiki-dolly-zoom].
- A hand-held camera reads as immediate, real and involved [nfs-handheld]. It can be a character's view, or anxious movement, as if the action were seen on the run [film-art, p. 199]. Too much distracts [nfs-handheld].
- A locked-off camera reads as stable and observing [uncited].

Speed:

- A move can be fluid, staccato or hesitant, and its speed can follow the music. In one example, a slow crane gains majesty and suspense [film-art, p. 202].
- At 24 frames a second, pan no faster than one image width every 7 seconds, or it judders. Higher frame rates allow faster pans, and high-contrast scenes judder more. Judge the speed by what must stay readable. A whip pan is the deliberate exception [red-panning].
- Start and end a move on a still frame. Do not cut in the middle of an important move [mascelli].

In the renderer [inference]:

- a push in or pull out is `Camera.zoom` changed over time with `ramp(_:_:_:_:_:_:)` or `easeInOut`
- a pan is `Camera.x`, and a tilt is `Camera.middle`
- `handheld(_:_:seed:)` adds hand-held drift in points
- `punch(_:_:_:)` is a short zoom in on a beat, and `shake(_:_:_:)` a short shake
- `Look.backgroundStreak` smears the wallpaper sideways for a whip pan
- there is no true dolly zoom, but zooming the camera in while `Look.backgroundZoom` zooms the wallpaper out is the nearest thing

## Lens and focus

The renderer has no lens. These describe the effects that `Look` imitates.

- A long lens flattens depth: planes look squashed together, and movement towards the camera seems to take longer [film-art, pp. 169 to 170]. It separates a subject from a busy background and makes the background loom larger next to the subject [videomaker-compression].
- A wide lens stretches depth and exaggerates movement towards the camera [film-art, p. 168].
- Selective focus steers attention to one plane. A focus pull moves attention between planes inside one shot [film-art, pp. 173 to 174]. Use it to redirect attention, reveal a hidden detail or show a dawning realisation. It needs planes clearly apart, and its timing should follow the action [videomaker-rack].

In the renderer [inference]:

- `Look.backgroundZoom` above 1 imitates a long lens
- `backgroundBlur`, `dockBlur`, `subjectBlur`, `cursorBlur` and `foregroundBlur` set the focus of each layer
- a focus pull moves sharpness from one layer to another over a beat or 2

## Composition

- Keep one main point of interest. Put it near a thirds intersection rather than dead centre, and do not split the frame in half with the horizon [mascelli].
- Keep the point of interest in about the same part of the screen across a cut to a closer shot, so the eye does not have to jump [mascelli]. This is Murch's eye trace [murch-blink, from p. 17].
- Lead room: leave space in the direction the subject moves or looks [mascelli] [wiki-lead-room]. Too little lead room creates tension, which you can use on purpose [mediasmarts].
- Headroom: put the eyes about a third of the way down. Tighter shots need less headroom. Too much is dead space and too little feels cramped [wiki-headroom]. Do not let the frame edge cut through a joint [mascelli].
- Horizontal lines read as calm, vertical ones as strong and diagonal ones as energy or conflict [mascelli]. Another source maps these differently, so treat them as loose [mediasmarts].
- These draw visual weight: movement, things coming towards the camera, the top of the frame, bright or warm objects, and things on their own [mascelli].
- Movement from left to right reads as natural, and from right to left as forceful [mascelli].
- Symmetry is formal and restful and suits quiet scenes. Asymmetry is dynamic [mascelli]. Centred one-point symmetry draws the viewer in: Kubrick uses it for dread and Wes Anderson for deadpan comedy [pvc-symmetry].
- A frame within the frame, such as a window or doorway, adds depth and points at the subject [mascelli] [nfs-composition].
- Leading lines pull the eye to the subject. Chaotic lines add unease [nfs-composition].
- A small figure in a large empty space reads as isolated. The space must really be empty, not cluttered [nfs-isolation].
- Build depth with overlapping planes, parallax and movement towards or away from the camera [mascelli].
- Things entering the frame create suspense or surprise. A glance or a sound can suggest what is outside it [film-art, p. 186].

Screen direction:

- Keep the camera on one side of the line of action. Something that leaves frame left enters the next shot from the right [wiki-180].
- To cross the line, show the turn, cut to a neutral head-on shot, or move across the line inside one shot [mascelli] [wiki-180].
- Crossing the line hurts the viewer's sense of space but barely affects whether they follow or enjoy the story [wiki-180]. This matches Murch's ranking.

## The vertical frame

Most of this comes from practitioners, not textbooks. No standard cinematography text on vertical framing was found.

- Compose for vertical from the start. A crop of a widescreen composition often feels cramped [premiumbeat-vertical]. Vertical is not widescreen cut down for a phone [nfs-vertical].
- A wide frame suits places and landscapes, and a tall frame suits portraits and tall subjects [qub-vertical]. The human figure is vertical, so a vertical frame feels closer [adorama-vertical].
- Width is scarce. 2 subjects side by side crowd the edges. Stage them in depth instead, or cut between single shots with matching eyelines [qub-vertical].
- A sideways tracking move feels odd in a tall frame, because the eye misses the top and bottom while it follows the movement [qub-vertical].
- A wide vertical framing leaves empty space above the subject. Fill it with something that matters, or reframe [qub-vertical].
- The rule of thirds still applies, with the eyes near a top intersection [csu-vertical].
- TikTok's buttons and text cover the top, the bottom and the right edge. The safe areas section of the `tiktok-videos` skill's strategy.md has this project's limits.

For this project [inference]:

- use height for depth: the wallpaper, the Dock, the cats and the foreground stack up the frame
- prefer push ins, tilts and focus pulls to long sideways pans
- keep the cat in the middle band, clear of the post caption and the buttons
