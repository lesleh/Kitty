# Worth sharing first

Changing an older video's file needs the user's agreement, so this is a proposal for the user to pick from. A shared version can also be added beside the old copies, which leaves those videos alone. The list is ranked by how many videos would use the part and how little work the move is:

1. `opaquePixels`, into `picture/sprites.swift`. It is the basis of every pixel effect (crumble, burst, the pixels video), and timber repeats it.
2. The slow-middle leap curve, into `picture/motion.swift` beside `arc`, which is already there. Cursor and install each write it inline.
3. `Track.mix`, into `sound/main.swift`. Eight other videos call it from the music video's file.
4. The code explainer kit from made (source panels, pixel tags, the dark room, the doorway dive), into a `picture/code.swift`. Waves already borrows almost all of it, so the next explainer video would start with it.
5. The rest of the Dock kit (`InstallDock`, its gap for a new icon, `drawCrittersIcon`), into `picture/dock.swift`. Lonely, catman and typing all borrow it from install. The icons in the screenshot are done.
6. Lonely's subtitles and tear, into `picture/film.swift` and `picture/layers.swift`. Typing borrows them, and `drawSubtitle` is unused because lonely wrote its own. The rain and bars are done.
7. Mouse's sound effects (`thud`, `squeak`, `patter`, `hiss`, `growl`, `sting`), into `sound/main.swift`. This is only tidying, as they read nothing from the mouse video and any video can call them where they are.

Before moving any of these, rename the clashing names: `drawRewind`, `drawRuler`, `drawFrames` and `drawLane` each exist in 2 videos with different meanings.
