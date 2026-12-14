# Light, colour and sound

How the grade, the light and the sound carry feeling. Citation keys are in [sources.md](sources.md).

## Contrast and affinity

This is the main rule for every visual and sound choice.

- Contrast means difference and raises intensity. Affinity means similarity and lowers it [block-review] [ut-graphing].
- It applies to 7 parts of the picture: space, line, shape, tone, colour, movement and rhythm [block-review] [block-slides].
- Intensity is relative. A pastel scene inside a saturated film becomes intense because it differs from everything around it [block-review]. So you can only spend contrast you have saved: hold affinity early, so the peak has something to differ from.
- Block is known for plotting story intensity over time, with each visual part designed to follow it or to work against it [uncited]. Neither the book nor his graphs were reachable.
- Each part can stay constant, change steadily, or jump [uncited].
- At the peak, change several parts at once: the grade, the sound and the cutting rhythm. Build towards it with one part rising steadily [inference from block-review].

In the renderer: `Grade.mix(_:_:_:)` gives a steady change between 2 grades. `shot.flash`, a cut and a sound hit on one frame give the jump.

## Light

- High-key light, near 1:1 key to fill, reads as bright, safe or comic. Low-key light, about 8:1, reads as drama, threat or noir [studiobinder-lighting].
- Motivated light has a visible cause in the scene, such as a lantern the actors carry [studiobinder-lighting]. So give every change in the grade a cause the viewer can see: night falling, a screen glowing, a lamp coming on [inference].
- Practical lights are lamps, candles and screens inside the frame [practicals]. A glowing screen or Dock icon can be the practical.
- Horror lighting rules, from cinematographers in American Cinematographer [asc-terror]:
  - shadows are where the audience does not want to be, so put the character in light with darkness round them
  - partial sight of the threat is scarier than a full view
  - cold green-blue light marks an unsafe place
  - in 'The Exorcist', the stairs get darker as they lead towards the threat
  - silhouettes and backlight, such as the shower curtain in 'Psycho', are among its tools
  - set a lighting pattern, then break it, to make the viewer anxious
- Warm light usually reads as comfort and cool light as tension. These are conventions that films often turn round, horror most of all [fiveable-lighting].

In the renderer: `Grade` lift, contrast and exposure set high-key or low-key. `shot.night` darkens the scene. `Look.vignette` closes the dark edges in round the subject.

## Colour

- A colour script is a short version of the film's feelings in colour and light, one panel per beat. Pixar's production designer calls it a map, and puts the emotion before the technique [eggleston-moma] [eggleston-awn]. Write one before you render: a grade or swatch for each beat, then check the row reads as the story's feeling.
- Colour can show progress. In 'Finding Nemo' the water gets murkier the further it is from home, so each cut back to the ocean shows how far they have come [eggleston-moma].
- Long dark stretches "can get really depressing" [eggleston-moma]. Keep dark passages short.
- Colour can belong to a character. In 'Up', colour arrives with Ellie, drains out when she dies, and returns with the adventure. Danger scenes go dark [romano-up]. In 'Toy Story', Andy's room uses primary colours and Sid's world is near monochrome [eggleston-moma].
- Complementary colours, opposite on the wheel, give the most colour contrast and so the most intensity. Analogous colours give affinity and calm [block-slides] [colour-schemes].
- A character can move through colours as they change [colour-schemes].
- Desaturation is bleak and narrow, and focuses the viewer [kroll-grading]. 'Saving Private Ryan' was desaturated to look like 1940s newsreel [spr-asc]. Desaturation for memory or flashback is a common convention [uncited].
- Teal and orange: warm skin and subject against cool shadows makes the subject stand out and the background fall back. Overuse made it a blockbuster cliche [teal-orange].

In the renderer: a warm `gain` with a cool `lift` is the teal and orange split. `Grade.drained` is the desaturated look.

## Grading

- "Contrast is directly correlated to tension." Lifted blacks and soft highlights feel dreamy. Saturation feels lively. Warm feels inviting and cool feels clinical [kroll-grading].
- Push the grade a little. Heavy grades show [kroll-grading].
- Genre looks [kroll-grading] [silence-and-genre]:
  - documentary: neutral, so it reads as objective
  - romance and romantic comedy: warm highlights, soft contrast
  - action and thriller: cool
  - horror: either sickly green and low saturation, or high contrast with saturated red. The sources disagree, so treat this as a tendency
  - noir: deep shadow, muted colour, strong contrast
- A disaster film is usually desaturated and contrasty [uncited].
- Hold one base look across shots, so only the changes you mean carry meaning [inference from block-review].
- Grain reads as film or documentary texture. Bloom reads as dreamy or magical. A vignette pulls focus in. A white flash is a contrast spike, and it weakens each time you use it [uncited, except the last point, from block-review].

## How sound changes the picture

These come from Michel Chion's 'Audio-Vision', chapter 1 [chion-av].

- Added value: sound gives an image meaning that seems to come from the image itself. Most falls, blows and explosions on screen only feel solid because of their sound. So every impact needs a sound, or it has no weight.
- Synchresis: a sound and an image event that happen together weld into one, even when the sound is not realistic [basanta-synchresis]. A chiptune blip reads as the cat's paw if it starts on the paw's exact frame.
- Empathetic music follows the scene's mood and rhythm. Anempathetic music carries on, unmoved, like a machine, and this makes the feeling stronger. The shower still running after the murder in 'Psycho' is Chion's example. Cheerful music that keeps playing through a disaster can be funnier or sadder than music that reacts.
- Sound gives a still image a sense of time. Uneven sound animates the picture more than steady sound. An irregular pulse keeps attention more than a regular one, though a too-regular cycle can also create tension. To build tension, make the rhythm irregular, not only faster.
- High, bright sound pulls attention.
- Acousmatic sound comes from a source you cannot see. A character heard and not seen seems to be everywhere and to know everything, and showing the source takes those powers away [acousmetre]. An offscreen scratch or squeak builds threat or curiosity until the reveal.

## Sound design and the mix

- Murch: speech is "encoded", music is "embodied", and sound effects sit between. More than about 2 and a half layers of one kind blur into a crowd. Spread across kinds, about 5 layers stay clear [murch-transom]. So play no more than 2 effects of one kind at once, and drop the music under an effect that must be heard.
- Vary the density of the mix over time. A constantly dense mix tires the ear [murch-transom].
- A gradual slope to silence lets the viewer bring their own feelings [murch-transom].
- In 'The Godfather' restaurant scene, an unexplained train screech plays where music would be [godfather-train]. Silence is stronger with a tiny sound in it [godfather-train], so "silence" means a faint tick or room tone, not digital zero.
- A hard cut to silence marks importance and builds tension. It also gives the music's return its force [silence-and-genre].
- A J-cut starts the next shot's sound before its picture. An L-cut carries the sound over the next picture [j-cut]. Both join shots smoothly.
- A sting is a 1 to 5 second phrase that marks a dramatic or comic beat on its exact frame [sting]. Use one per big beat. Many stings flatten each other [inference from block-review].
- Foley is sound recorded to match the picture, starting with footsteps [foley]. Here, make every footstep and landing sound on the animation's own frames.
- Mickey-Mousing syncs music to every action, as 'Steamboat Willie' did. Serious drama avoids it as too literal, but it suits comedy and cartoons [mickey-mousing]. Sync the slapstick hits, such as a pounce, a fall or a bonk, and let stretches run unsynced so the hits stand out [inference from block-review].
- The ear is quicker than the eye at timing, so cut on the downbeats and sync points of the sound [chion-av].
