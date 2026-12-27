# Worth sharing first

Changing an older video's file needs the user's agreement, so this is a proposal for the user to pick from. The list is ranked by how many videos would use the part and how little work the move is:

1. `Camera.blend`, into `picture/shot.swift`. It is copied in 7 videos and needs nothing from any of them, so one function replaces every copy.
2. Mouse's sound effects (`thud`, `squeak`, `patter`, `hiss`, `growl`, `sting`), into `sound/main.swift`. `thud` has 12 callers and about 8 inline copies, and the shared `pounce` has its own copy of it.
3. `opaquePixels`, into `picture/sprites.swift`. It is the basis of every pixel effect (crumble, burst, the pixels video), and timber repeats it.
4. The slow-middle leap curve, into `picture/motion.swift` beside `arc`, which is already there. Cursor and install each write it inline.
5. `Track.mix`, into `sound/main.swift`. Eight other videos call it from the music video's file.
6. A drumroll and a rewind warble, as `Effects` methods. They are copied 5 times and 3 times, with no dependencies.
7. The hush before the drop, as a helper over `Shot`. About 12 videos repeat the same lines with slightly different numbers.
8. The code explainer kit from made (source panels, pixel tags, the dark room, the doorway dive), into a `picture/code.swift`. Waves already borrows almost all of it, so the next explainer video would start with it.
9. A Dock kit (`InstallDock`, the Dock crops, an icon with a lift and a squash), into a `picture/dock.swift`. Five videos cut icons from the screenshot their own way.
10. Lonely's film pieces (rain, bars, subtitles, tear), into `picture/film.swift`. Typing borrows them, catman has copies, and `drawSubtitle` there is unused because lonely wrote its own.

Before moving any of these, rename the clashing names: `drawRewind`, `drawRuler`, `drawFrames` and `drawLane` each exist in 2 videos with different meanings.
