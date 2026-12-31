# Video toolkit

The index of every part of the videos worth using again, grouped by the job it does. Read all of it when you plan a video, then open only the files for the parts you choose.

Each line gives the part's name, how ready it is, what it is good for, and its file in [toolkit/](toolkit/). There, the entry with the same name has a frame grab, where the code is, which videos use it and when, and what it depends on. A part is listed once, under its main job, so look in more than one group.

- **call**: works from a new video as it is, or is shared code
- **borrow**: the code is there, but it is tied to its video. It needs its sprites drawn, or a copy with your own times and places
- **copy**: a few lines or a pattern to follow, not code to call

## Before you borrow

Every `20*.swift` file is compiled into every video, so a video can call any top-level function, type or `Effects` method from another video's file. That makes borrowing cheap, but it has 4 risks:

- **the sprites may be wrong**: everything from a video dated up to 29 December 2026 was made for the old Benjie, and most of it for the old Hazel. Update costumes, extra poses, walk and run frame counts, and anything placed on a head or face, as 'Older videos have the wrong sprites' in [SKILL.md](SKILL.md) says. The frame grabs show the old cats too
- the other video's helper often reads that video's own cue enum or Dock positions, so check what it reads before you call it
- a borrowed sprite only exists if your `.sh` runs the same `draw_sprites` step, such as `stages/lonely.py` or the `ictool` icon export
- names are global, so a new function called `arc`, `thud`, `spot`, `move` or `drawRuler` can clash with one that already exists

Change an older video's file only when the user asks. If you need a part that is tied to one, borrow it as it is, or ask the user before moving it into a shared file. [toolkit/sharing.md](toolkit/sharing.md) ranks the parts most worth moving.

All code paths in the entries are under `tools/video`. If a line number is wrong, search for the name. The `update-toolkit` skill keeps the index and the entries current.

## Hook in the first second

- **Flash-forward cold open** (copy): start on the climax, then jump back to the start. `transitions.md`
- **Something tiny shot to look huge** (borrow): hide the real size, so a wide shot becomes the reveal or the joke. `transitions.md`
- **Giant eye close-up** (borrow): one eye fills the frame, for menace or a sudden start. `props.md`
- **Phone footage that flattens into the render** (borrow): start on real footage of the Mac, then become the animation. `props.md`
- **Real photo with pixel Zs** (borrow): the real cats, to say "this is about these two". `props.md`
- **Cat on a real keyboard** (call): the cat stands in a real photo or video, as if he got out of the screen. `props.md`
- **Zoom to one pixel** (borrow): an impossible zoom that makes people wait to see where it stops. `camera.md`

## Build tension or suspense

- **Hush before the drop** (call): lights down, a slow push in and a growing shake before the payoff. `transitions.md`
- **Fast cuts on a heartbeat** (copy): shots that get shorter and closer until something has to give. `transitions.md`
- **Slow motion by remapping the clock** (call): stretch the moment before the payoff while the music keeps time. `transitions.md`
- **Beat grid that speeds up** (borrow): hits come faster and faster, for panic or a chase. `timing.md`
- **Tempo counter** (borrow): shows the speed climbing, then "0 bpm" when it all stops. `music-visuals.md`
- **Point of view along the Dock** (borrow): see through the cat's eyes, for stalking or creeping. `camera.md`
- **Tilt that stops dead** (copy): tilt up from a calm face to a threat, and stop with a jolt. `camera.md`
- **Stand-off in 2 strips** (borrow): two enemies stare each other down, or a cat and a cursor. `camera.md`
- **Glowing eyes in the dark** (borrow): something is watching. `cat.md`
- **Big countdown** (borrow): 3, 2, 1 to a moment, or to nothing. `on-screen-lines.md`
- **Silhouette that changes shape** (borrow): a mystery cat, with a clue on each beat. `sprites.md`
- **Giant shadow that shrinks to the cat** (borrow): someone terrifying has caught him, and it is only his mum. `cat.md`

## Land the drop or a hit

- **Hit punch, shake and combo pop** (copy): make every swat land, and count them. `camera.md`
- **Juice ladder** (call): flash, punch and shake in one call, at 3 strengths. `transitions.md`
- **Freeze frame and hit stop** (copy): hold on the moment of contact, so a hit feels heavy. `transitions.md`
- **Swat on the beat** (call): the basic paw swat, timed to strike exactly on the beat. `cat.md`
- **Shared bursts** (call): dust, confetti, ripples, pop text and speed lines for any scene. `particles.md`
- **Burst into pixels** (borrow): the cat explodes, for the biggest drops. `cat.md`
- **Props flung by a blast** (borrow): a blast sends the things around it flying. `particles.md`
- **Things flung off and bouncing** (borrow): loose parts scatter, bounce to rest and fly home. `particles.md`
- **Snow burst on impact** (borrow): something heavy hits a snowy Dock. `particles.md`
- **Thing falls apart into its own pixels** (borrow): break a big object without it looking like bricks. `particles.md`
- **Firework that opens into a face** (borrow): the biggest celebration, starring him. `particles.md`
- **Glyph burst** (borrow): shatter something into letters. `particles.md`
- **Hero reveal and roll over** (copy): white frames, then a low-angle hero shot. `cat.md`
- **Coat swap on the beat** (copy): a quick change of cat, for a reveal, a list or a makeover. `cat.md`
- **Signal in the sky and a big title** (borrow): a superhero title slam. `props.md`

## Get a laugh

- **Half-hearted swat** (copy): a swat that cannot be bothered. `cat.md`
- **Eye roll** (copy): the cat is not impressed. `cat.md`
- **Limp confetti** (borrow): a sad little celebration, for an anticlimax. `particles.md`
- **Heart bar** (borrow): a progress bar for love that will not fill up. `props.md`
- **Cartoon getaway** (borrow): legs spin on the spot, then he shoots off and crashes out of sight. `cat.md`
- **Rigid cat carried like furniture** (borrow): lifted stiff, for clumsy old behaviour. `cat.md`
- **Carried by the scruff** (borrow): limp and fed up in the cursor's grip. `sprites.md`
- **Balloon inflate in steps** (borrow): the cat swells up, absurdly, before a burst. `cat.md`
- **Fight behind a sleeping cat** (borrow): chaos out of focus while someone sleeps through it. `props.md`
- **Cursor that dodges swats** (copy): tease the cats with something they cannot hit. `cat.md`
- **Scissors cursor** (call): the viewer's own cursor is the villain. `props.md`
- **Exclamation pop** (borrow): a cat wakes with a start. `props.md`
- **Tied up with string** (borrow): run rings round a cat who does not care. `cat.md`
- **Notification badge** (borrow): a count that gets out of hand. `mac.md`
- **Terrible photo** (borrow): the worst possible picture of a cat, taken with care. `props.md`
- **Jump into a container, and out again** (borrow): he hides, badly, with his legs sticking out. `cat.md`

## Show a feeling

- **Close-up on the eyes** (copy): let a look carry the moment. `camera.md`
- **Sad eyes and a frown** (borrow): sad or teary, ginger only. `sprites.md`
- **Falling tear** (call): one tear, for real or mock sadness. `cat.md`
- **Personal rain cloud** (borrow): it is only raining on him. `particles.md`
- **Shiver** (copy): cold, scared or purring. `cat.md`
- **Falling pixel heart** (borrow): love arrives, beats and lands. `particles.md`
- **Yawn, then doze** (borrow): bored, content or a gentle ending. `cat.md`
- **Colour grade that changes mood** (call): cold and lonely to warm and happy in a moment. `transitions.md`
- **One thing in colour** (call): the only thing that matters to him, in a grey world. `looks.md`
- **Letterbox bars** (call): tell people to take this bit seriously, even as a joke. `transitions.md`

## Change scene, or go back in time

- **Rewind with rolling white lines** (call): undo what just happened, or get back to frame 0. `transitions.md`
- **Pause sign, then a VHS rewind** (borrow): "hold on, let me explain". `transitions.md`
- **VHS rewind with a tracking band** (call): a longer, rougher tape rewind. `transitions.md`
- **Glitch tear** (call): a hard, broken cut for 3 frames. `transitions.md`
- **Whip pan between cats** (copy): jump from one cat to the other to compare or react. `camera.md`
- **Dive through a doorway** (call): travel into another place through a small gap. `camera.md`
- **Dive into a Dock icon** (borrow): the cat leaves or arrives by an app. `cat.md`
- **Iris out on a face** (borrow): an old-fashioned ending on one character. `transitions.md`
- **Fade out from the edge in** (borrow): a quiet way for the cat to vanish. `cat.md`

## Move the camera or the cat

- **Blend between named framings** (call): the everyday camera move between set shots. `camera.md`
- **Camera that pulls back with height** (call): follow a cat that goes up the screen. `camera.md`
- **Leap arc** (call): any jump or pounce. `cat.md`
- **Climb and swat on a rope** (borrow): he goes up something, or bounces off the edge of the frame. `cat.md`
- **Fall under gravity with a growing shadow** (borrow): a long drop and a hard landing. `cat.md`
- **Dangle from the cursor with the app's physics** (borrow): pick a cat up and swing him. `cat.md`
- **Afterimage trail** (borrow): make one fast or slow move easy to follow. `cat.md`
- **Dust trail behind a run** (copy): zoomies. `particles.md`
- **Chase worked out a tick at a time** (borrow): one cat runs after another without them sliding or bumping. `timing.md`
- **One take, with no cuts** (borrow): tell a whole story in one shot, when cuts would feel jumpy or lose the place. `camera.md`

## Take a cat apart, or build one

- **Sprite to a list of pixels** (call): the start of any effect that moves single pixels. `sprites.md`
- **Crumble into a heap** (borrow): delete a cat, or give up on something. `cat.md`
- **Rows fly back home** (borrow): put a burst cat back together. `cat.md`
- **Rebuild a sprite row by row** (borrow): a satisfying fill that speeds up. `sprites.md`
- **Build a pose shape by shape** (borrow): a makeover, or how a pose is drawn. `sprites.md`
- **Cat turning to code** (borrow): something is wrong with him, or he is only software. `cat.md`
- **Red, green and blue split** (borrow): show what a pixel is made of. `cat.md`

## Set a look, light or weather

- **Film look** (call): blur, bloom and grain, so the desktop looks filmed. `looks.md`
- **Old sepia film** (call): a silent film, or anything long ago. `looks.md`
- **Night renderer** (borrow): a dark, stormy city film. `looks.md`
- **Warm pool of light and a rim light** (borrow): one safe, warm spot in the dark. `cat.md`
- **Broadcast replay look** (borrow): sports coverage of something silly. `looks.md`
- **Stage lights** (borrow): a gig. `looks.md`
- **Chunky golden light** (call): far too much glory for something small. `looks.md`
- **Beam from above** (borrow): someone is in trouble, or on trial. `looks.md`
- **Tree lights and a glowing star** (borrow): Christmas, with lights on the beat. `looks.md`
- **Looping snow** (borrow): snowfall that loops with no jump. `particles.md`
- **Flakes past the lens** (borrow): depth in a snowy close-up. `particles.md`
- **Rain on the glass** (call): gloomy, seen through a window. `particles.md`
- **Rain past the lens with depth** (call): heavy rain in the scene itself. `particles.md`
- **Lightning** (borrow): storms, scares and sudden reveals. `particles.md`
- **Glint, glow and puffs** (call): a smug sparkle, a glare or a landing. `particles.md`
- **Code rain** (borrow): a computer world takes over. `particles.md`

## Set the story on the Mac

- **Dock with a new app icon** (borrow): show Critters being installed. `mac.md`
- **Dock that shrinks when an app quits** (borrow): an app goes away, and the cat's floor with it. `mac.md`
- **Dock icon that bounces** (call): an app wants attention. `mac.md`
- **Right-click menu** (borrow): show a feature the way people would find it. `mac.md`
- **Settings window** (borrow): pick a cat. `mac.md`
- **Permission dialog** (call): a cat asks for something, or nags until the pile of them buries the cursor. `mac.md`
- **Small window** (call): a frame on the desktop to put any scene in. `mac.md`
- **Listing window** (borrow): someone is trying to sell, post or give something away. `mac.md`
- **Battery window with a cable** (borrow): the Mac is about to die, or a cat is about to kill it. `mac.md`
- **Edge of the screen** (borrow): the end of his world, to walk into. `mac.md`
- **Message bubbles and typing dots** (borrow): cats texting, or waiting for a reply. `mac.md`
- **Code editor that types itself** (borrow): someone is coding, with no need to read it. `mac.md`
- **Selection box** (call): the cursor selects a cat like a file or a layer. `explain.md`

## Explain how something works

- **Real source code on screen** (borrow): the real Swift, readable and coloured. `explain.md`
- **Highlighted line of code** (borrow): point at the line that is running now. `explain.md`
- **Dark room inside the code** (borrow): a place for an explainer to happen. `explain.md`
- **Timeline with cue markers** (borrow): how a video is timed. `explain.md`
- **The video inside itself** (borrow): refer to an earlier moment of this same video. `explain.md`
- **Frame split into its layers** (borrow): what one frame is made of. `explain.md`
- **Frame rebuilt from a paste log** (borrow): how one frame is drawn, step by step. `explain.md`
- **Film strip that speeds up until it plays** (borrow): how still frames become movement. `explain.md`
- **Grid over the sprite** (borrow): how small the cat is, pixel by pixel. `explain.md`
- **Bounding boxes and a pixel ruler** (borrow): measure a change in size or a tiny move. `explain.md`
- **Flight arcs and target marks** (borrow): where flying things will land. `explain.md`
- **Scan line for a rebuild** (borrow): follow a rebuild up the cat. `explain.md`
- **Physics rods** (borrow): show the forces behind a swing. `explain.md`
- **Grid of sprite frames** (borrow): how many drawings one animation takes. `explain.md`
- **Red marker circle and arrows** (borrow): point at something, rudely or as clickbait. `explain.md`
- **Telestrator lines** (call): analyse a move like a sports pundit. `explain.md`

## Show or play with the music

- **Hits taken from the score** (copy): swats and props that land on real notes. `timing.md`
- **Drum kit that reacts** (borrow): a cat plays the drums. `music-visuals.md`
- **Bauble that swings on its note** (borrow): any hanging thing that rings. `music-visuals.md`
- **Instruments falling into a pile** (borrow): a band that builds one part at a time. `music-visuals.md`
- **Floating music notes** (borrow): someone is enjoying the tune. `particles.md`
- **Piano roll** (borrow): show every part of the tune at once. `music-visuals.md`
- **Lane of notes** (borrow): follow one part's notes by name. `music-visuals.md`
- **Row of keys lit by the notes** (borrow): show which notes are playing. `music-visuals.md`
- **Waveform of the real soundtrack** (borrow): show that sound is numbers. `music-visuals.md`
- **Standing wave for each note** (borrow): show how instruments differ. `music-visuals.md`
- **Music tricks** (borrow): chase music, rewinds, a sad or slow theme, silence, a villain's tremolo, a piano that follows the picture, a fanfare that comes out of a doorway. `sound.md`
- **Sound effects table** (call): every swipe, thud, squeak, creak, rain, drumroll and projector, and where it is. `sound.md`

## Dress or pose the cats

- **Hats that stay on the head** (borrow): Santa hat and antlers that follow any pose. `sprites.md`
- **Silent film costumes** (borrow): hero, bored damsel, villain mouse and a wind-up train. `sprites.md`
- **Masks and capes** (borrow): a superhero or a burglar. `sprites.md`
- **Costume by repainting outside the face** (borrow): a whole-body onesie. `sprites.md`
- **Hair over the head** (borrow): an emo fringe. `sprites.md`
- **Headphones and an outline** (borrow): a cat listening to music. `sprites.md`
- **Props stamped onto a pose** (borrow): put something in his paws. `sprites.md`
- **New poses from old ones** (borrow): a head-first dive and a flat sploot. `sprites.md`
- **Old version of a sprite from git** (borrow): before and after a redesign. `sprites.md`

## Give the cats something to play with

- **Ball of yarn with physics** (borrow): a toy that bounces, rolls and dangles. `props.md`
- **Mouse and its hole** (borrow): something to chase that gets away. `props.md`
- **Door that swings and slams** (borrow): a way in, a way out, or a shock. `props.md`
- **Sliding glass door to a garden** (borrow): somewhere he wants to be, until he can. `props.md`
- **Prop that tips about a pivot** (borrow): climb it until it falls over. `props.md`
- **Anvil on a rope** (borrow): something heavy that is going to fall on someone. `props.md`
- **Giant pixel number** (call): a year, a score or a count that he can stand on and push over. `props.md`
- **Bowl of cat food** (borrow): something he should want, and does not. `props.md`

## Put words on screen

- **Title captions** (call): the default look for on-screen lines. `on-screen-lines.md`
- **Impact captions and hits** (call): lines that slam and jolt on a hit. `on-screen-lines.md`
- **Word colours and the heart glyph** (call): match a word to the thing it names. `on-screen-lines.md`
- **Empty on-screen line to clear the screen** (call): get the words out of the way of a big moment. `on-screen-lines.md`
- **On-screen lines built a syllable at a time** (copy): sing along with a sound. `on-screen-lines.md`
- **Serif subtitles** (call): a serious documentary voice. `on-screen-lines.md`
- **Silent film title cards** (call): narration on a card of its own. `on-screen-lines.md`
- **Pixel tags** (copy): small labels such as "before" and "after". `on-screen-lines.md`
- **Label slammed across the bars** (copy): one shouted label, such as "PLOT TWIST!". `on-screen-lines.md`
- **System font text** (call): text that looks like macOS. `on-screen-lines.md`

## Make it loop, or make it quickly

- **Loop seams** (copy): end on the wind-up to frame 0, so replays run on. `timing.md`
- **Borrowing another video's scenes** (copy): a new video from old scenes, the cheapest way there is. `timing.md`
- **Frame-exact cues for a TikTok sound** (copy): cut to a sound added at posting. `timing.md`
- **Replay of a log from the app** (borrow): play back what the real app did. `timing.md`

## Whole sequences that worked

- **Zoom into one pixel and rebuild (pixels)** (copy): shrink a thing to nothing, then fill it back in. `recipes.md`
- **Delete and rebuild (glowup)** (copy): mock the old one, delete it, build the new one. `recipes.md`
- **Instant replay (replay)** (copy): analyse one silly moment as sport. `recipes.md`
- **Inflate, burst and rebuild (blowup)** (copy): too much of something, until it pops. `recipes.md`
- **Effects added one at a time (vfx)** (copy): the same moment again and again, better each time. `recipes.md`
- **Chase that stops dead (mouse)** (copy): speed up and up, then nothing. `recipes.md`
- **Sad to happy on the drop (lonely)** (copy): 14 seconds of gloom, then company. `recipes.md`
- **Flash-forward, rewind and snap back (glitch)** (copy): start at the worst moment, then explain it. `recipes.md`
- **Tree falls in slow motion (timber)** (copy): a disaster everyone can see coming. `recipes.md`
- **Clue by clue reveal (sphynx)** (copy): a mystery guest, one hint a beat. `recipes.md`
- **Air swat in slow motion (yarn)** (copy): miss, miss, then a perfect hit. `recipes.md`
- **Right-click to Settings (install)** (copy): show off a feature as a story. `recipes.md`
- **Into the code and back out (made)** (copy): go behind the scenes and come back. `recipes.md`
- **Notes as waves (waves)** (copy): explain one idea with 2 examples. `recipes.md`
- **Heartbeat to plot twist (catman)** (copy): a thriller that turns out to be something else. `recipes.md`
- **The pile builds, then flies off (band)** (copy): add one thing a bar, then clear the lot. `recipes.md`
- **Photo, then pixels, then the photo (playfight)** (copy): real cats, their pixel versions, then the real ones. `recipes.md`
- **Theme built part by part (music)** (copy): hear each part alone, then all together. `recipes.md`
- **Tiny train reveal (silent)** (copy): a huge threat that turns out to be tiny. `recipes.md`
- **Epic, then the truth (duel)** (copy): build up a grand fight, then cut to how small it really is. Has a moon, blossom and silhouettes. `recipes.md`
- **Begs for it, then does not want it (letmeout)** (copy): nag, get it, walk away. `recipes.md`
- **The voice complains, he proves it (huss)** (copy): act out a ranting TikTok sound, with one goal for it to ruin. `recipes.md`
- **The threat he does not notice (anvil)** (copy): play the danger straight, then show he was never worried. `recipes.md`
- **Midnight, and nothing happens (newyear)** (copy): break the thing everyone is waiting for, then fix it with a bang. `recipes.md`
