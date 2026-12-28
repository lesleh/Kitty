# The Mac: Dock, windows and messages

## Dock with a new app icon

The real Dock opens a gap with the Critters icon, its running dot and a hover label.

![Install at 19.7 s: the icon with its Critters label](dock-new-icon.jpg)

- Where: `2026-12-03-install.swift:76` `InstallDock`, `:123` `drawInstallDock`, `:139` `drawCrittersIcon`, `:171` `drawDockLabel`, `:200` `installDesktop`
- Used in: install throughout; lonely, typing and dino borrow it
- Status: tied to install, borrowed by 3 videos
- To share: depends on positions measured in `desktop.webp` and on the `ictool` icon step, which `2026-12-10-lonely.sh` and `2026-12-10-catman.sh` copy; a good start for a shared `picture/dock.swift`

## Dock that shrinks when an app quits

A Dock rebuilt from crops of the screenshot loses its Messages icon and closes up, then grows back.

![Grounded at 9.2 s: Messages gone and the Dock closed up](dock-shrink.jpg)

- Where: `2026-12-07-grounded.swift:72` `GroundedDock`
- Used in: grounded at 9 to 9.4 s and 18 to 18.4 s; catman borrows its crops
- Status: tied to grounded, borrowed by catman
- To share: split the crops, which can be shared, from grounded's timing

## Dock icon that bounces

An icon cut from the screenshot, with plain Dock pasted over its spot, hops like macOS asking for attention, or squashes and springs.

![Lonely at 12.2 s: the Critters icon at the top of a hop](icon-bounce.jpg)

- Where: `picture/dock.swift:152` `ScreenshotIcon`, with `picture/dock.swift:226` `ScreenshotIcon.attention` for the hops and `picture/dock.swift:238` `ScreenshotIcon.spring` for the squash; the originals are `2026-12-10-lonely.swift:301` `lonelyIconLift`, `:308` `lonelyIconSquash`; `2026-12-14-typing.swift:302` `typingMessagesIcon` to `:347` `typingDrawIcon`; `2026-12-16-dino.swift:99` `dinoIconLift`, `:109` `dinoMusicIcon`; `2026-12-07-blowup.swift:214` `messagesBounce`; `2026-12-09-made.swift:345` `drawHammer`
- Also: `ScreenshotIcon.all` is all 4 of the screenshot's icons, cut to their outlines so no Dock moves with them, and `ScreenshotIcon.jolt` is the lift of one knocked into the air by something heavy
- Used in: lonely at 12 to 14 s; typing at 12 to 14 s and 19.5 s; dino on every stomp; blowup at 12 to 14 s; made at 36 to 38.5 s; anvil at 11.1 to 11.85 s, all 4, nearest first
- Status: shared in `picture/dock.swift`; the older videos keep their own copies
- To share: already shared for Music, Messages or any icon in the screenshot, given its place. The Critters icon still needs install's `drawCrittersIcon`

## Notification badge

A red badge on a Dock icon counts up 1, 3, 8 and on to 99+.

![Blowup at 13.3 s: Messages at 36](icon-badge.jpg)

- Where: `2026-12-07-blowup.swift:222` `drawMessages`, `:202` `messagesFrame`
- Used in: blowup at 12 to 14 s
- Status: tied to blowup
- To share: pass in the counts and the bounce times

## Right-click menu

A light macOS context menu pops at the click, with a blue highlight on the chosen row.

![Install at 13.8 s: Settings highlighted](context-menu.jpg)

- Where: `2026-12-03-install.swift:222` `drawInstallMenu`, `:216` `installMenuItems`; text by `:149` `installLine` and `:161` `drawInstallLine`
- Used in: install at 13.5 to 13.95 s
- Status: tied to install
- To share: make the items and the highlight parameters

## Settings window

A macOS window springs open with a grid of cat portraits, the chosen one outlined in blue.

![Install at 14.2 s: the window springing open](settings-window.jpg)

- Where: `2026-12-03-install.swift:267` `InstallWindow`, `:294` `drawInstallSettings`, `:371` `installChoicePoint`
- Used in: install at 14 to 14.45 s
- Status: tied to install
- To share: a small window frame is shared, as `MacWindow` below; the cells are the app's

## Message bubbles and typing dots

An iMessage typing bubble pops in with 3 pulsing dots, blue texts grow from their tails, and "Read" fades in under the last.

![Typing at 8 s: "u up" and "I'm bored"](message-bubbles.jpg)

- Where: `2026-12-14-typing.swift:192` `typingBubble`, `:211` `typingText`, `:223` `TypingDots`, `:243` `TypingTexts`, `:271` `TypingBrb`
- Used in: typing at 0 to 9.75 s and 18.75 s
- Status: tied to typing
- To share: easy; it uses install's `installLine`

## Code editor that types itself

A dark macOS window with coloured bars for code, typed in at 24 characters a second, with a caret blinking on the beat.

![Playfight at 7.2 s: the editor over the Dock](code-editor.jpg)

- Where: `2026-12-08-playfight.swift:312` `PlayfightWork.draw`
- Used in: playfight at 4 to 19 s
- Status: tied to playfight
- To share: take a start time instead of `PlayfightCue.cut`; for real, readable code use 'Real source code on screen' in [explain.md](explain.md)

## Permission dialog

The box a Mac asks permission with: a cat's face as the app's icon, 2 lines of text and 2 buttons. It pops up with a wooden bonk, and a pile of them stands in for nagging.

![Letmeout at 0 s: the first dialog](permission-dialog.jpg)

![Letmeout at 7.4 s: the pile](dialog-pile.jpg)

- Where: `picture/mac.swift:80` `PermissionDialog`, whose `button(_:)` gives the cursor a place to click; the bonk is `alertBonk`, in [sound.md](sound.md); the pile is in `2026-12-27-letmeout.swift:196` `letMeOutScene`, with times from `LetMeOutCue.asks`
- Used in: letmeout at 0 to 8 s
- Status: the dialog is shared in `picture/mac.swift`; the pile is tied to letmeout
- To share: already shared. It takes the coat, the lines and the button names. For the pile, copy the few lines that place each dialog with `hash`

## Small window

A small macOS window with its shadow, 3 buttons and a title, for a video to draw anything in.

![Letmeout at 9.5 s: the window called Outside](sliding-door.jpg)

- Where: `picture/mac.swift:42` `MacWindow`
- Used in: letmeout throughout
- Status: shared in `picture/mac.swift`
- To share: already shared. Its title bar suits a window about 110 points wide, so a bigger one looks thin at the top

## Listing window

A classified-ad window with a big title, a photo slot that starts empty, and a blue Post button that turns to "Posting...". It tips, drops and jolts.

![Huss at 5 s: Benjie sits on it while the cursor shoves him](listing-window.jpg)

- Where: `2026-12-27-huss.swift:95` `HussListing`, `:361` `hussJolt`; the tip and the drop are in `:454` `hussOnListing`
- Used in: huss at 0 to 2.5 s, 4 to 5.9 s, 7.9 to 10.8 s and 12.1 to 13.4 s
- Status: tied to huss, but ready to call: its place and posting time are parameters
- To share: pass in the title, the window's name and the photo, which it reads from `hussPhoto`

## Battery window with a cable

The charge in big figures, with a cable plugged into the window's edge that goes anywhere, such as through a cat's mouth.

![Huss at 11.5 s: 2%, charging, for now](battery-cable.jpg)

- Where: `2026-12-27-huss.swift:194` `HussBattery`, `:247` `drawHussCable`, `:272` `drawHussPlug`, `:280` `drawHussSparks`; the chewing is `:593` `hussChew` and the snapped ends are in `:653` `hussBite`
- Used in: huss at 10.8 to 14.2 s
- Status: tied to huss, but the window, cable, plug and sparks are ready to call: none of them reads huss's cues
- To share: move them to `picture/mac.swift`, with the battery's colour set by its charge, as it is always red

## Edge of the screen

The desktop moves over to show the Mac's black bezel on the left, so something can walk into the end of the screen.

![Huss at 7.2 s: about to walk into it](screen-edge.jpg)

- Where: `2026-12-27-huss.swift:512` `hussWalk`
- Used in: huss at 5.9 to 7.9 s
- Status: tied to huss
- To share: a function that takes the bezel's width and draws the desktop, moved over, at the `.desktop` depth. Everything else in the shot has to move by the same amount
