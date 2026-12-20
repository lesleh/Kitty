// The grounded video, made 2026-12-07: the ginger cat no longer floats in mid-air. Let go of him and he falls
// back onto the Dock, legs splayed, and lands crouched. A rewind shows how he used to sit in mid-air wherever he
// was dropped. Then he is dragged against the end of the Dock, shuffles over when an app quits and the Dock
// shrinks, and is dropped from the top of the screen on the drop. The last fall leads into frame 0.
//
// The Dock is built from the stock icons in desktop.webp, moved right so both of its ends are in the shot.
// The cues are for the picture and the sound. The rest is built into one of them: the picture with -D PICTURE
// and the sound with -D SOUND. The swings are the app's own Kitty/Engine/Dangle.swift, which the picture build
// compiles. The thud comes from 2026-12-04-mouse.swift and the rewind lines from 2026-12-04-glowup.swift.

import Foundation

#if PICTURE
import CoreGraphics
#endif

/// The cat no longer floats in mid-air: let go, he falls back onto the Dock. He is dragged against the
/// Dock's end, shuffles over as it shrinks, and is dropped from the top of the screen on the drop.
struct GroundedVideo: Video {
    let name = "grounded"
    #if PICTURE
    func scene(_ t: Double) -> Shot { groundedScene(t) }
    var captions: [(Double, String)] { groundedCaptions }
    var pixelCaptions: PixelCaptions? { groundedPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.grounded() }
    #endif
}

/// When things happen in the grounded video.
enum GroundedCue {
    /// He lands from the fall that frame 0 is in the middle of.
    static let firstLanding = 0.25
    /// The picture rewinds to how it used to be, and he is let go in mid-air, where he stays.
    static let rewind = 2.5
    static let old = 3.0
    /// Back to now: picked up, lifted, and dragged left.
    static let pickUp = 5.5
    static let drag = 6.0
    /// The cursor carries on past the end of the Dock, and he stops there. The cursor's ease crosses the end
    /// about 0.48 seconds into its second-long move.
    static let atTheEnd = 6.48
    static let letGo = 8.0
    static let landing = 8.5
    /// Messages quits: its icon pops away and the Dock shrinks, so he shuffles over.
    static let quit = 9.0
    static let shuffle = 9.3
    static let lift = 11.0
    /// The hush: yanked to the top of the screen, then let go so he lands on the drop.
    static let yank = Music.breakdown + 0.2
    static let highLetGo = Music.breakdown + 0.25
    static let drop = Music.drop
    static let question = 16.0
    /// The cursor moves off beside him, and he swats it: the paw hits on the beat.
    static let grudge = 16.5
    /// Messages opens again and the Dock grows back.
    static let reopen = 18.0
    static let pickUpAgain = 18.5
    /// Let go into the fall that frame 0 is in the middle of.
    static let lastLetGo = 19.75
}

// MARK: - Picture

#if PICTURE

let groundedCoat = Coat.ginger

/// The Dock built for the video: Xcode, Music and Messages, a divider and the Trash, centred on the screen.
/// Positions are measured from the Dock in desktop.webp, whose left end is at the screenshot's edge.
enum GroundedDock {
    static let top = 755.0
    static let bottom = 836.5
    static let width = 305.0
    static let pitch = 66.0
    static let centre = 236.8
    /// The rounded end, and a plain stretch of the bar to fill the middle, cut from the right of the real Dock.
    static let capWidth = 17.0
    static let cap = desktop.cropping(
        to: CGRect(
            x: (width - capWidth) * pixelsPerPoint, y: (top - 1) * pixelsPerPoint,
            width: (capWidth + 1) * pixelsPerPoint, height: (bottom - top + 2) * pixelsPerPoint))
    static let strip = desktop.cropping(
        to: CGRect(
            x: 200 * pixelsPerPoint, y: (top - 1) * pixelsPerPoint, width: 5 * pixelsPerPoint,
            height: (bottom - top + 2) * pixelsPerPoint))
    /// Water from just above the real Dock's left end, mirrored down over it, so it matches what is around it.
    static let waterWidth = 180.0
    static let waterHeight = bottom - top + 8
    static let water = desktop.cropping(
        to: CGRect(
            x: 0, y: (top - 2 - waterHeight) * pixelsPerPoint, width: waterWidth * pixelsPerPoint,
            height: waterHeight * pixelsPerPoint))
    /// Each icon with the running dot under it, by its centre on the real Dock.
    static let iconTop = 766.0
    static func icon(_ centre: Double, width: Double = 56) -> CGImage? {
        desktop.cropping(
            to: CGRect(
                x: (centre - width / 2) * pixelsPerPoint, y: iconTop * pixelsPerPoint,
                width: width * pixelsPerPoint, height: (bottom - 2 - iconTop) * pixelsPerPoint))
    }
    static let xcode = icon(37)
    static let music = icon(103)
    static let messages = icon(169)
    static let divider = icon(217.5, width: 8)
    static let trash = icon(264.75)

    /// How far Messages has gone, from 0 to 1, as the Dock shrinks after it quits and grows when it opens again.
    static func gone(_ t: Double) -> Double {
        if t < GroundedCue.quit + 0.05 { return 0 }
        if t < GroundedCue.reopen { return easeInOut(clamp01((t - GroundedCue.quit - 0.05) / 0.3)) }
        return 1 - easeInOut(clamp01((t - GroundedCue.reopen) / 0.3))
    }

    /// The Messages icon's size: it pops away as Messages quits, and bounces back in when it opens.
    static func messagesScale(_ t: Double) -> Double {
        if t < GroundedCue.quit { return 1 }
        if t < GroundedCue.reopen { return 1 - easeIn(clamp01((t - GroundedCue.quit) / 0.15)) }
        let u = clamp01((t - GroundedCue.reopen - 0.15) / 0.25)
        return u > 0 ? easeOutBack(u) : 0
    }

    /// The Dock's ends at `t`.
    static func ends(_ t: Double) -> (left: Double, right: Double) {
        let w = width - pitch * gone(t)
        return (centre - w / 2, centre + w / 2)
    }

    static func draw(_ t: Double, ctx: CGContext) {
        guard let cap, let strip, let water else { return }
        let (left, right) = ends(t)
        let shift = gone(t) * pitch
        let y = top - 1
        let h = bottom - top + 2
        ctx.saveGState()
        ctx.interpolationQuality = .high
        // The real Dock's left end, under water.
        ctx.saveGState()
        ctx.translateBy(x: 0, y: 2 * (top - 2))
        ctx.scaleBy(x: 1, y: -1)
        drawImage(water, in: CGRect(x: 0, y: top - 2 - waterHeight, width: waterWidth, height: waterHeight), ctx: ctx)
        ctx.restoreGState()
        drawImage(strip, in: CGRect(x: left + capWidth, y: y, width: right - left - 2 * capWidth, height: h), ctx: ctx)
        drawImage(cap, in: CGRect(x: left - 1, y: y, width: capWidth + 1, height: h), flipped: true, ctx: ctx)
        drawImage(cap, in: CGRect(x: right - capWidth, y: y, width: capWidth + 1, height: h), ctx: ctx)
        func place(_ image: CGImage?, _ centre: Double, width: Double = 56, scale: Double = 1) {
            guard let image, scale > 0 else { return }
            let w = width * scale
            let iconH = (bottom - 2 - iconTop) * scale
            drawImage(
                image, in: CGRect(x: left + centre - w / 2, y: bottom - 2 - iconH, width: w, height: iconH), ctx: ctx)
        }
        place(xcode, 37)
        place(music, 103)
        place(messages, 169, scale: messagesScale(t))
        place(divider, 217.5 - shift, width: 8)
        place(trash, 264.75 - shift)
        ctx.restoreGState()
    }
}

/// Where the cat's window sits on the Dock, by its left edge: home, near the middle, and the left end.
let groundedHome = 171.0
let groundedLeftEnd = GroundedDock.centre - GroundedDock.width / 2
let groundedShuffled = GroundedDock.centre - (GroundedDock.width - GroundedDock.pitch) / 2

/// The scruff's offset from the window's left edge, and how high it is above the ground when he sits.
let scruffX = 16.5 * spritePixel
let scruffDrop = 6.5 * spritePixel
let scruffOnTheDock = ground - 32 * spritePixel + scruffDrop

/// The app's fall: points a second, every second.
let groundedGravity = 2000.0

/// The cursor while it holds the cat, y pointing down. The hand stops at the ends of the Dock.
enum GroundedHand {
    static let dragHeight = ground - 250 - 32 * spritePixel + scruffDrop
    static let highHeight = ground - 562.5 - 32 * spritePixel + scruffDrop

    static let dragging = [
        Key(GroundedCue.pickUp, groundedHome + scruffX, scruffOnTheDock),
        Key(GroundedCue.drag, groundedHome + scruffX, dragHeight),
        Key(GroundedCue.drag + 1, 40, dragHeight),
        Key(GroundedCue.drag + 1.3, 75, dragHeight - 5),
        Key(GroundedCue.drag + 1.6, 30, dragHeight + 5),
        Key(GroundedCue.letGo, 45, dragHeight),
    ]
    static let lifting = [
        Key(GroundedCue.lift, groundedShuffled + scruffX, scruffOnTheDock),
        Key(12.7, groundedHome + scruffX, 487),
        Key(GroundedCue.yank, groundedHome + scruffX, 470),
        Key(GroundedCue.yank + 0.2, groundedHome + scruffX, highHeight, easeOut),
        Key(GroundedCue.highLetGo, groundedHome + scruffX, highHeight),
    ]
    static let again = [
        Key(GroundedCue.pickUpAgain, groundedHome + scruffX, scruffOnTheDock),
        Key(19.3, groundedHome + scruffX, dragHeight, easeOut),
        Key(19.55, groundedHome + scruffX + 4, dragHeight - 4),
        Key(GroundedCue.lastLetGo, groundedHome + scruffX, dragHeight),
    ]
    static let holds: [(from: Double, to: Double, keys: [Key])] = [
        (GroundedCue.pickUp, GroundedCue.letGo, dragging),
        (GroundedCue.lift, GroundedCue.highLetGo, lifting),
        (GroundedCue.pickUpAgain, GroundedCue.lastLetGo, again),
    ]

    /// Where the cursor is while it holds him, or nil when it does not.
    static func cursor(_ t: Double) -> CGPoint? {
        holds.first { t >= $0.from && t < $0.to }.map { path($0.keys, t) }
    }

    /// The scruff: the cursor, kept to where his whole window is over the Dock.
    static func hand(_ t: Double) -> CGPoint? {
        guard let cursor = cursor(t) else { return nil }
        let (left, right) = GroundedDock.ends(t)
        let x = min(max(cursor.x, left + scruffX), right - 32 * spritePixel + scruffX)
        return CGPoint(x: x, y: max(cursor.y, highHeight))
    }
}

/// The dangling frames the app's physics picks while he is held, a frame a tick. Each pick-up starts it afresh.
let groundedSwings: [DangleState?] = {
    var states: [DangleState?] = []
    var dangle: Dangle?
    for n in 0..<Int(duration * fps) {
        let t = Double(n) / fps
        guard let hand = GroundedHand.hand(t) else {
            dangle = nil
            states.append(nil)
            continue
        }
        let up = CGPoint(x: hand.x, y: -hand.y)
        if dangle == nil { dangle = Dangle(hand: up) }
        dangle?.update(hand: up, elapsed: 1 / fps)
        let body = Double(dangle!.bodyAngle)
        let limbs = Double(dangle!.limbAngle)
        func step(_ angle: Double, _ size: Double, _ most: Int) -> Int {
            min(most, max(-most, Int((angle / size).rounded())))
        }
        states.append(
            DangleState(
                body: body, limbs: limbs, lean: step(body, DangleFrames.leanStep, DangleFrames.leans),
                swing: step(limbs, DangleFrames.swingStep, DangleFrames.swings)))
    }
    return states
}()

/// A fall: let go at `from`, `height` points above the Dock, landing at `lands`, with his window's left edge at `x`.
struct GroundedFall {
    let from: Double
    let height: Double
    let x: Double
    var lands: Double { from + (2 * height / groundedGravity).squareRoot() }

    func height(_ t: Double) -> Double { max(0, height - groundedGravity / 2 * pow(t - from, 2)) }
}

let groundedFalls = [
    GroundedFall(from: GroundedCue.lastLetGo - duration, height: 250, x: groundedHome),
    GroundedFall(from: GroundedCue.letGo, height: 250, x: groundedLeftEnd),
    GroundedFall(from: GroundedCue.highLetGo, height: 562.5, x: groundedHome),
    GroundedFall(from: GroundedCue.lastLetGo, height: 250, x: groundedHome),
]

/// The camera, zoomed out to the whole screen while he is high up, and close once he is on the Dock. His
/// window's top stays clear of the caption where the screen allows.
func groundedCamera(catX: Double, height: Double) -> Camera {
    let zoom = 2.0 - easeInOut(clamp01(height / 180))
    let scale = width / screen.width * zoom
    let feet = ground - (1350 - Double(videoHeight) / 2) / scale
    let catTop = ground - height - 32 * spritePixel
    let clear = catTop + (Double(videoHeight) / 2 - 600) / scale
    return Camera(x: catX + 64, zoom: zoom, feet: 1350, below: 200, middle: min(feet, clear))
}

/// A shadow on the Dock under the falling cat, growing as he comes down.
func fallShadow(catX: Double, height: Double, ctx: CGContext) {
    let near = 1 - clamp01(height / 400)
    let w = 24 * spritePixel * (0.4 + 0.6 * near)
    ctx.setFillColor(CGColor(gray: 0, alpha: 0.08 + 0.14 * near))
    ctx.fill(CGRect(x: catX + 64 - w / 2, y: ground - spritePixel, width: w, height: spritePixel))
}

/// The cursor when nothing is held, y pointing down.
func groundedFreeCursor(_ t: Double) -> CGPoint {
    let home = groundedHome + scruffX
    let keys = [
        Key(GroundedCue.lastLetGo - duration, home, GroundedHand.dragHeight),
        Key(0.5, 330, 330, easeOut),
        Key(5.0, 330, 330),
        Key(GroundedCue.pickUp, home, scruffOnTheDock),
        Key(GroundedCue.letGo, 45, GroundedHand.dragHeight),
        Key(9.0, 40, 380, easeOut),
        Key(10.0, 40, 380),
        Key(GroundedCue.lift, groundedShuffled + scruffX, scruffOnTheDock),
        Key(GroundedCue.highLetGo, home, GroundedHand.highHeight),
        Key(14.5, home, GroundedHand.highHeight),
        Key(GroundedCue.grudge - swatHitsAfter, home + 82, 672, easeOut),
        Key(GroundedCue.grudge, home + 86, 670),
        Key(GroundedCue.grudge + 0.25, 440, 540, easeOut),
        Key(17.75, home, 460),
        Key(18.3, home, scruffOnTheDock),
        Key(GroundedCue.pickUpAgain, home, scruffOnTheDock),
        Key(GroundedCue.lastLetGo, home, GroundedHand.dragHeight),
        Key(duration + 0.5, 330, 330, easeOut),
    ]
    return path(keys, t < 1 ? t + duration : t)
}

/// He sits on the Dock where `x` puts him, landing crouched, sulking, shuffling and swatting as the cues say.
func groundedOnTheDock(_ t: Double, x: Double, landed: Double, cursor: CGPoint) -> Shot {
    var shot = Shot(coat: groundedCoat)
    shot.catX = x
    let since = t - landed
    shot.pose = since < 0.3 ? Pose(animation: "crouch") : Pose(eyes: .named("fed-up"))
    if t >= GroundedCue.quit && t < GroundedCue.lift {
        let walked = (t - GroundedCue.shuffle) * 40
        let distance = groundedShuffled - groundedLeftEnd
        shot.catX = groundedLeftEnd + min(max(0, walked), distance)
        if walked > 0 && walked < distance {
            shot.pose = Pose(animation: "walk", frame: Int((t - GroundedCue.shuffle) / 0.15) % 4)
        }
    }
    if t >= GroundedCue.question {
        shot.pose = Pose(eyes: eyes(lookingAt: cursor, catX: shot.catX))
        if let frame = clipFrame(swatClip.0, swatClip.1, t - GroundedCue.grudge + swatHitsAfter) {
            shot.pose = Pose(animation: "swat-right", frame: frame)
        }
    }
    if since < 0.5 {
        shot.add(Dust(at: CGPoint(x: x + 30, y: ground), age: since, seed: 3))
        shot.add(Dust(at: CGPoint(x: x + 98, y: ground), age: since, seed: 7))
    }
    shot.shake = shake(t, landed, landed == GroundedCue.drop ? 30 : 16) + shake(t, GroundedCue.grudge, 22)
    shot.camera = groundedCamera(catX: shot.catX, height: 0)
    shot.camera.zoom += punch(t, landed, landed == GroundedCue.drop ? 0.25 : 0.12) + punch(t, GroundedCue.grudge, 0.12)
    shot.cursor = cursor
    return shot
}

/// Now, as the app is: held, falling or on the Dock.
func groundedNow(_ t: Double) -> Shot {
    let cursor = GroundedHand.cursor(t) ?? groundedFreeCursor(t)
    if let hand = GroundedHand.hand(t),
        let state = groundedSwings[min(groundedSwings.count - 1, Int((t * fps).rounded()))]
    {
        var shot = Shot(coat: groundedCoat)
        shot.catX = hand.x - scruffX
        let frameTop = hand.y - scruffDrop
        let lift = (ground - 32 * spritePixel - frameTop) / spritePixel
        shot.pose = Pose(animation: "dangle", frame: state.frame, eyes: .named("fed-up"), lift: lift)
        shot.cursor = cursor
        shot.camera = groundedCamera(catX: shot.catX, height: lift * spritePixel)
        for at in [GroundedCue.pickUp, GroundedCue.lift, GroundedCue.pickUpAgain] {
            clicks([at], at: cursor, t, into: &shot)
        }
        if t >= GroundedCue.atTheEnd && t < GroundedCue.letGo { shot.shake = shake(t, GroundedCue.atTheEnd, 10) }
        return shot
    }
    // The fall he is in, or the last one he landed from.
    let fall = groundedFalls.last { t >= $0.from } ?? groundedFalls[0]
    let height = fall.height(t)
    if height > 0 {
        var shot = Shot(coat: groundedCoat)
        shot.catX = fall.x
        shot.pose = Pose(
            animation: "fall", frame: Int((t - fall.from) / 0.12) % 2, eyes: .gaze(0, 1), lift: height / spritePixel)
        shot.cursor = cursor
        clicks([fall.from], at: cursor, t, into: &shot)
        shot.camera = groundedCamera(catX: fall.x, height: height)
        shot.draw(.desktop) { ctx in fallShadow(catX: fall.x, height: height, ctx: ctx) }
        return shot
    }
    return groundedOnTheDock(t, x: fall.x, landed: fall.lands, cursor: cursor)
}

/// 2.5 to 3 s. The landing again, backwards and fast, with rewind lines.
func groundedRewinding(_ t: Double) -> Shot {
    let since = t - GroundedCue.rewind
    var shot = groundedNow(GroundedCue.rewind - since * 5)
    shot.shake = 0
    shot.night = 0.25 * (0.5 + 0.5 * sin(since * 70))
    shot.draw(.screen) { ctx in drawRewind(age: since, ctx: ctx) }
    return shot
}

/// How high the old cat floats, in sprite pixels.
let floatLift = 35.0

/// 3 to 5.5 s. How it used to be: let go in mid-air, he stays there, with his shadow under him. The cursor
/// sweeps under him to show there is nothing there.
func groundedFloating(_ t: Double) -> Shot {
    var shot = Shot(coat: groundedCoat)
    shot.catX = groundedHome
    let scruff = ground - 32 * spritePixel - floatLift * spritePixel + scruffDrop
    let cursor = path(
        [
            Key(GroundedCue.old, groundedHome + scruffX, scruff),
            Key(3.5, 360, 700, easeOut),
            Key(4.7, 110, 700),
            Key(5.3, 200, 690),
        ], t)
    shot.cursor = cursor
    clicks([GroundedCue.old], at: cursor, t, into: &shot)
    // The app's sitting frame, with its shadow drawn in the window's bottom row, so the shadow floats with it.
    let gaze = eyes(lookingAt: CGPoint(x: cursor.x, y: cursor.y + floatLift * spritePixel), catX: groundedHome)
    shot.pose = Pose(animation: "drawn", eyes: gaze, lift: floatLift, sprite: "cat-\(groundedCoat.rawValue)-sit-0")
    shot.draw(.desktop) { ctx in
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
        ctx.fill(
            CGRect(
                x: groundedHome + 6 * spritePixel, y: ground - (1 + floatLift) * spritePixel, width: 24 * spritePixel,
                height: spritePixel))
    }
    shot.camera = groundedCamera(catX: groundedHome, height: floatLift * spritePixel)
    shot.flash = 0.4 * exp(-(t - GroundedCue.old) * 10)
    return shot
}

func groundedScene(_ t: Double) -> Shot {
    var shot: Shot
    switch t {
    case GroundedCue.rewind..<GroundedCue.old: shot = groundedRewinding(t)
    case GroundedCue.old..<GroundedCue.pickUp: shot = groundedFloating(t)
    default: shot = groundedNow(t)
    }
    if t >= GroundedCue.pickUp && t < GroundedCue.pickUp + 0.2 {
        shot.flash = 0.4 * exp(-(t - GroundedCue.pickUp) * 10)
    }
    // The hush: lights down while he is held high, then a flash as he lands on the drop.
    if t >= Music.breakdown && t < GroundedCue.drop { shot.night = 0.45 * clamp01((t - Music.breakdown) / 0.2) }
    if t >= GroundedCue.drop { shot.flash = max(shot.flash, 0.7 * exp(-(t - GroundedCue.drop) * 8)) }
    // The Dock goes under everything else on the desktop.
    shot.layers.insert(Drawing(depth: .desktop) { ctx in GroundedDock.draw(t, ctx: ctx) }, at: 0)
    return shot
}

// Few words, each held 2 seconds or more. The empty captions clear the screen for the falls from high up.
let groundedCaptions: [(Double, String)] = [
    (0.0, "my Mac cat is\n*grounded*"),
    (GroundedCue.old, "it used to *float*"),
    (GroundedCue.pickUp, "now it's stuck\nto the *Dock*"),
    (GroundedCue.quit, "app quits?\nit *shuffles*"),
    (GroundedCue.lift, "from the *top*?"),
    (Music.breakdown, ""),
    (GroundedCue.drop, "*gravity*"),
    (GroundedCue.question, "what should it\nlearn *next*?"),
    (GroundedCue.pickUpAgain, ""),
]

let groundedPixelCaptions = PixelCaptions(
    groundedCaptions,
    hits: [
        (GroundedCue.firstLanding, true), (GroundedCue.old, true), (GroundedCue.atTheEnd, false),
        (GroundedCue.landing, true), (GroundedCue.quit, false), (GroundedCue.drop, true), (GroundedCue.grudge, true),
    ],
    impacts: [GroundedCue.drop], style: .box)

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// A slide whistle falling from high to low over a fall from `from` to `to`, played from `start` to `end`,
    /// so a fall that crosses the loop can be played in two parts.
    func fallWhistle(from: Double, to: Double, start: Double, end: Double) {
        let length = to - from
        var phase = 0.0
        track.add(at: start, length: end - start, gain: 0.1) { u in
            let p = (start - from + u) / length
            phase += 1500 * pow(0.28, p) / sampleRate
            return triangle(phase) * min(1, u * 40) * min(1, (end - start - u) * 40)
        }
    }

    /// The grounded video's sound effects.
    func grounded() {
        // The fall frame 0 is in the middle of, then the landing.
        let lastLands = GroundedCue.lastLetGo + 0.5
        fallWhistle(from: GroundedCue.lastLetGo - duration, to: GroundedCue.firstLanding, start: 0, end: 0.25)
        thud(GroundedCue.firstLanding, gain: 0.7)
        // The rewind: a fast warble falling away, then let go in mid-air, and nothing happens.
        var phase = 0.0
        track.add(at: GroundedCue.rewind, length: GroundedCue.old - GroundedCue.rewind, gain: 0.12) { u in
            phase += (1600 - 2400 * u + 200 * sin(2 * .pi * 18 * u)) / sampleRate
            return square(phase) * min(1, u * 30)
        }
        click(GroundedCue.old)
        pop(4.0, 0.7)
        // Now: picked up, dragged against the end of the Dock, let go, and down.
        click(GroundedCue.pickUp)
        whoosh(GroundedCue.drag, length: 0.8, gain: 0.25)
        thud(GroundedCue.atTheEnd, gain: 0.3)
        click(GroundedCue.letGo)
        fallWhistle(
            from: GroundedCue.letGo, to: GroundedCue.landing, start: GroundedCue.letGo, end: GroundedCue.landing)
        thud(GroundedCue.landing, gain: 0.7)
        // Messages quits, the Dock shrinks, and he shuffles over.
        pop(GroundedCue.quit, 0.8)
        whoosh(GroundedCue.quit + 0.05, length: 0.3, gain: 0.2)
        for i in 0..<6 { tick(GroundedCue.shuffle + Double(i) * 0.15, gain: 0.1) }
        // Up, up, then let go in the hush to land on the drop.
        click(GroundedCue.lift)
        track.add(
            at: GroundedCue.lift, length: 2, gain: 0.05,
            glide(from: 300, to: 900, over: 2) >>> { s, u in
                s * min(1, u * 4) * min(1, (2 - u) * 8)
            })
        whoosh(GroundedCue.yank, length: 0.25, gain: 0.3)
        click(GroundedCue.highLetGo)
        fallWhistle(
            from: GroundedCue.highLetGo, to: GroundedCue.drop, start: GroundedCue.highLetGo, end: GroundedCue.drop)
        thud(GroundedCue.drop, gain: 1)
        tick(GroundedCue.drop, gain: 0.5)
        // The question, the swat, Messages back, and up again into frame 0.
        pop(GroundedCue.question, 1.1)
        swipe(GroundedCue.grudge)
        thud(GroundedCue.grudge, gain: 0.7)
        pop(GroundedCue.reopen + 0.15, 1.2)
        click(GroundedCue.pickUpAgain)
        click(GroundedCue.lastLetGo)
        fallWhistle(from: GroundedCue.lastLetGo, to: lastLands, start: GroundedCue.lastLetGo, end: duration)
    }
}

#endif
