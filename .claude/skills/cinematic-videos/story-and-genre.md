# Staging, story and genre

How to make a tiny cat read clearly, how to build a story in 20 to 70 seconds, and what makes a film genre read at once. Citation keys are in [sources.md](sources.md).

## Staging

- Staging is the main animation principle: present each idea so it is "completely and unmistakably clear", using placement, light, shadow and the camera angle, and cutting detail that does not help [thomas-johnston, pp. 53 to 56]. So give each shot one idea. A shot with 2 ideas becomes 2 shots [inference].
- Anticipation prepares the viewer for an action, like a golfer's backswing [thomas-johnston, pp. 51 to 52]. Play the crouch before every leap. The camera's version is a small move against a big one, such as a slight pull back before a push in [inference].
- Timing is how many frames an action takes. Light things react faster than heavy ones [thomas-johnston, pp. 64 to 65]. Spacing is how the frames sit inside that time. Animators use a drawing every 2 frames for ordinary action, and every frame for very fast action and accents [williams-survival].
- Slow in and slow out: more frames near the start and end of a move [thomas-johnston]. Ease every camera move in and out. Simple smoothing towards a target only eases out [keren-scroll], so it starts with a jerk [inference]. Use a straight, uneased move only for a snap or a whip [inference].
- Follow-through: loose parts keep moving after the body stops, then settle. A "moving hold", such as breathing, keeps a still character alive [thomas-johnston, pp. 59 to 62]. For the camera, overshoot a fast move slightly and settle [inference].
- Exaggeration keeps the truth of an action but pushes it, because a perfect copy of reality looks dull [thomas-johnston, pp. 65 to 66]. A 32-pixel cat cannot act subtly, so push the pose holds, the speed gap between anticipation and action, and the camera's reaction [inference].
- Secondary action supports the main action and must not compete with it [thomas-johnston, pp. 63 to 64].
- Natural motion follows arcs. Only machines move in straight lines [thomas-johnston, pp. 62 to 63]. Send a leap along a curve.
- Avoid "twins", where the left and right sides mirror each other, because they look stiff [thomas-johnston, pp. 66 to 68].

## Readability at 32 pixels

- Hold each main pose long enough to register. Tex Avery held poses a few frames so his takes stayed readable [kirupa-avery].
- A take, the cartoon reaction, has 4 parts: the start, an anticipation the opposite way, the accent (the most extreme pose, felt more than seen), and the settle, which is the pose the viewer reads. The article's timing examples, at 24 frames a second: ease into the anticipation over about 6 frames and pop to the accent in one, or settle over about 7 [som-takes].
- A double take adds a look away and a look back before the accent, with the head turns about 3 frames apart [som-takes].
- The cat cannot squash or stretch, so build a take from a pose change, a camera punch on the accent frame and a sound hit [inference].
- These are common practice with no source found [uncited]:
  - the pose must read as a solid black silhouette
  - only one thing moves when you want the eye on it
  - the eye goes to light against dark, to movement and to the biggest thing
  - keep the cat off busy parts of the background, and darken or blur what is behind it

## The 2D camera

From Itay Keren's GDC talk on cameras in side-scrolling games [keren-scroll]:

- Keep attention on what matters and keep the important details in the frame.
- Move the camera as little as needed. Sudden, unpredictable movement is uncomfortable.
- Camera window: the camera stays still while the subject moves inside a box. Use it so small movements of the cat do not jiggle the frame.
- Platform snapping: hold the frame during a jump and reframe on landing.
- Forward focus: leave more space ahead of the subject in the direction it moves.
- Attractors: pull the camera towards something of interest, such as the mouse or the threat.
- Zoom to fit: frame 2 subjects together, for a standoff or a chase.
- Camera shake: the camera breaks from the player's control, to show an event is stronger than the character.

The multiplane camera put painted layers at different distances, so far layers move slower than near ones and the scene gains depth [multiplane].

In the renderer: `Look.backgroundShift` and `backgroundZoom` move the wallpaper as a far layer, and `Look.foreground` draws a near layer.

## Planning on paper

- Storyboard artists work from a beat board (one panel per main story moment) to thumbnails, then to rough boards. They find the emotional beats first [beat-boards].
- A board must be clear before it is polished. Cut any panel that does not serve the story. Pitching the panels out loud in order shows up the weak beats [beat-boards].
- Wide, medium and close are one continuum. A close-up marks an emotional moment or a story point [pixar-shots].

## Comic timing

This is the timing of a joke. [comedy.md](comedy.md) covers where the joke comes from.

- The rule of three: 2 beats set a pattern and the third breaks it [fiveable-comedy] [rule-of-three]. The break must surprise but still follow from what came before [rule-of-three].
- A cut to the reaction, including the double take, marks the joke [fiveable-comedy].
- The longer hold on the anticipation is what makes the accent hit [som-takes].
- Tony Zhou's essay on Edgar Wright lists his visual comedy tools [zhou-wright] [premiumbeat-wright]:
  - things enter the frame in funny ways
  - people leave the frame in funny ways
  - "there and back again", the same move or shot repeated in reverse
  - match cuts between scenes
  - the perfectly timed sound effect
  - action in sync with the music
  - very dramatic lighting changes
  - the broken fence gag
- Wright, like Eisenstein and Ozu, uses what is outside the frame, and puts jokes into ordinary plot moments [zhou-wright].
- These are common practice with no source found [uncited]:
  - a still beat of about half a second to one second before a reveal
  - a deadpan character holding still while chaos happens round them
  - cutting away before the consequence and letting the sound tell it

## Story in 20 to 70 seconds

- The Story Spine, from improv teacher Kenn Adams and taught at Pixar: "Once upon a time... Every day... One day... Because of that... Until finally..." [story-spine].
- In a short video it shrinks to setup, the "one day" disruption, one to 3 escalations, the turn and the payoff [inference].
- Viewers admire a character more for trying than for succeeding [coats-22]. So give the cat a clear want in the first 3 seconds and let it try in plain sight [inference].
- Show, do not tell. With no dialogue, the picture has to carry the story [uncited].

## Genre conventions

Use these when a video parodies a genre. Each list is what makes it read at once.

Disaster film [disaster]:

- an expert's warning, ignored
- threats that grow from small incidents to the main catastrophe
- spectacle
- wide shots that make people tiny against the threat, and people looking up [uncited]
- camera shake [keren-scroll]

Heist [heist]:

- the team assembled, each member shown with their skill
- the plan explained, often cut together with doing it, and often left incomplete
- the job, where something goes wrong
- a twist where a character knew something the viewer did not

Horror [horror]:

- empty space in the frame, which makes the eye search for the threat
- silence or a low drone, then a sudden cut for the scare
- a false scare before the real one, traditionally a cat jumping out
- the wait matters more than the scare

Film noir [noir]:

- low-key, high-contrast black and white, with shadows filling the frame
- the striped shadows of Venetian blinds, which suggest a trap
- tilted Dutch angles for unease
- a weary voiceover in the past tense
- rain and neon [uncited]

Nature documentary, in the David Attenborough style [attenborough]:

- hushed, enthusiastic narration
- narration with orchestral music, which marks the footage as presented to you
- sweeping aerial landscapes
- long-lens shots from a distance, slow motion on the strike, present-tense narration and long waits on the animal [uncited]

Western standoff [western]:

- extreme close-ups of eyes cut against wide shots
- cutting that speeds up towards the draw
- cuts in time with the music. In 'For a Few Dollars More' a chiming pocket watch times the duel

Sports replay [replay]:

- the replay in slow motion
- graphics naming the angle and marking the point of contact
- telestrator lines drawn over the frame
- a branded wipe or sting into and out of the replay [uncited]

Film trailer [trailer-anatomy] [trailer-editing]:

- a cold open hook, then calm
- act one sets up the world quietly
- act 2 adds conflict, in mini scenes of 2 or 3 shots
- act 3 is a montage that speeds up
- the music is often cut first, in about 3 cues that match the acts
- climax, silence, cut to black, title card
- a "button" after the title: one more shot, usually a joke [trailer-anatomy]
- never resolve the story [trailer-anatomy] [trailer-editing]
- title cards come where a musical phrase resolves [trailer-editing]
- the low brass "braam" as punctuation. The 'Inception' trailers made it popular, and who did it first is disputed [braaam]

## What reads as cinematic in a small frame

- Black bars imitate a wide cinema frame [letterbox]. A real 2.39:1 band inside a 9:16 frame is very thin, so use partial bars as a "cinema" signal, and slide them in when the genre switches [inference].
- These are common practice with no source found [uncited]:
  - slow motion, with the camera still drifting
  - scale contrast: a tiny cat against a huge threat
  - a vignette, film grain and a grade for the genre
  - shallow focus faked by blurring the far layers
- Save camera shake for impacts [keren-scroll].
- Pair every lens effect with a sound [inference from chion-av].
