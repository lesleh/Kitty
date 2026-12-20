// The hunt video, made 2026-12-20: the cursor video's premise, remade. Ginger has hunted the cursor for 19 days and
// never caught it. It shakes itself huge to taunt him, dodges his ambush and leaves him face down in the Dock. A
// western standoff builds to his slow-motion leap in the hush. He catches it on the drop, it turns into the spinning
// beach ball in his paws, and the whole Mac freezes. The arrow escapes, force quits him from the Force Quit window,
// and he relaunches into frame 0's swat.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Ginger finally catches the cursor, as the beach ball, and freezes the Mac.
struct HuntVideo: Video {
    let name = "hunt"
    #if PICTURE
    func scene(_ t: Double) -> Shot { huntScene(t) }
    var captions: [(Double, String)] { huntCaptions }
    var pixelCaptions: PixelCaptions? {
        PixelCaptions(
            huntCaptions, hits: HuntCue.hits.map { ($0, $0 == HuntCue.crash || $0 == HuntCue.drop) },
            impacts: [HuntCue.drop])
    }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.hunt() }
    func musicParts(_ parts: Set<Part>) -> Track { huntMusic(parts) }
    #endif
}

/// Every moment the picture and the sound share.
enum HuntCue {
    /// The swats of the cold open, each in a new shot. Frame 0 is the first, and the last 2 are a double.
    static let swats = [0.0, 0.5, 1.0, 1.5, 1.75]
    /// The snap out to the whole Dock.
    static let wide = 2.0
    /// The cursor shakes, grows huge as macOS makes it, holds, and shrinks back.
    static let shake = 2.5
    static let grown = 3.25
    static let shrink = 3.75
    /// The ambush: he ducks behind the Trash, the cursor drifts close, he springs and swats, and it dodges.
    static let duck = 4.0
    static let spring = 5.3
    static let ambushSwat = 5.5
    /// The pounce: he turns, wiggles and leaps, and crashes into the Dock on bar 5's downbeat.
    static let pounce = 6.0
    static let wiggle = 6.5
    static let leap = 7.5
    static let crash = 8.0
    /// He sits up, fed up, and the cursor peeks back in.
    static let peek = 8.5
    /// The glare: still close on him, he turns to the cursor, then narrows his eyes, while the colour drains and the
    /// bars slide in over the bar.
    static let glare = 9.0
    static let narrow = 9.5
    /// The standoff: a cut on every beat, every half-beat from 12. The cuts switch between the cursor and him, and
    /// each one on him is closer on his eyes.
    static let standoff = 10.0
    static let cuts = [10.0, 10.5, 11.0, 11.5, 12.0, 12.25, 12.5, 12.75]
    /// The hush: his pupils go huge at the cursor, and he leaps in slow motion.
    static let hush = Music.breakdown
    static let pupils = 13.35
    static let launch = 13.6
    /// He catches it on the drop, holds there for a moment, then lands hugging it.
    static let drop = Music.drop
    static let release = 14.12
    static let land = 14.4
    /// The Mac hangs: the picture stutters, then holds, and the Force Quit window comes up.
    static let freeze = 15.0
    static let held = 15.4
    static let forceQuit = 16.0
    /// The ball turns back into the arrow, which leaves him frozen, flies to the Force Quit button and clicks it.
    static let escape = 17.0
    static let hover = 17.5
    /// The click: the Mac recovers and he is force quit, then he pops back in at home, and the arrow swoops back for
    /// frame 0's swat.
    static let recover = 18.0
    static let relaunch = 18.5
    static let swoop = 19.2

    /// The hits that jolt the captions.
    static let hits = swats + [wide, ambushSwat, crash, standoff, drop, recover]
}

#if PICTURE

// MARK: - Places

/// The cursor's spot at frame 0's swat, just clear of the paw.
let huntTarget = CGPoint(x: home + 128, y: ground - 62)
/// Where the cursor waits through the standoff, and where his head meets the ball on the drop.
let huntStandoffPoint = CGPoint(x: 360, y: 560)
/// The left edge of his frame where he crashes, and where he lands with the ball.
let huntCrashX = 40.0
let huntLandX = 190.0

/// A camera on a point of the desktop, by its middle.
func huntCamera(_ x: Double, _ middle: Double, _ zoom: Double, below: Double = 160) -> Camera {
    Camera(x: x, zoom: zoom, below: below, middle: middle)
}

func huntBlend(_ a: Camera, _ b: Camera, _ u: Double) -> Camera {
    huntCamera(lerp(a.x, b.x, u), lerp(a.middle!, b.middle!, u), lerp(a.zoom, b.zoom, u), below: max(a.below, b.below))
}

/// Frame 0's framing: the paw, the cursor and his face, with the Dock above TikTok's caption.
let huntFrame0 = huntCamera(280, 700, 2.6, below: 30)
/// The cold open's other 3 framings, one per cut.
let huntOpenCameras = [huntFrame0, huntCamera(268, 675, 3.4), huntCamera(300, 710, 2.1), huntCamera(262, 685, 3.0)]
/// The whole Dock, with the cursor parked right of it.
let huntWide = huntCamera(240, 600, 1.25)
/// The ambush, on him and the Trash.
let huntAmbushCamera = huntCamera(262, 660, 1.7)
/// The pounce, with room for the cursor over the Dock's apps.
let huntPounceCamera = huntCamera(214, 655, 1.5)
/// The crash, wide, then close on his face as he sits up.
let huntCrashWide = huntCamera(150, 690, 1.45)
let huntPeekCamera = huntCamera(104, 670, 2.6, below: 30)
/// The standoff's close-up on the cursor.
let huntCursorCamera = huntCamera(huntStandoffPoint.x + 6, huntStandoffPoint.y + 12, 6.0)

/// The middle of his eyes, on the desktop, when he sits at home.
let huntEyes = CGPoint(x: home + faceOffset.x + 1, y: 678)
/// The leap and the catch, wide enough for the Force Quit window above him once the Mac hangs.
let huntCatchCamera = huntCamera(320, 610, 1.6)

// MARK: - The pointer

enum HuntPointerKind {
    case arrow, ball
}

/// The beach ball's colours, a sixth of the wheel each.
let huntBallColours: [(Double, Double, Double)] = [
    (0.93, 0.27, 0.32), (0.98, 0.58, 0.16), (0.98, 0.84, 0.22), (0.32, 0.8, 0.36), (0.2, 0.56, 0.96),
    (0.6, 0.36, 0.86),
]

/// Draws the pointer at the origin: the arrow by its tip, the ball by its middle. `size` scales it, and `spin` turns
/// the ball's wheel, in turns.
func drawHuntPointer(
    _ kind: HuntPointerKind, size: Double, spin: Double, glow: Double, press: Double = 0, ctx: CGContext
) {
    ctx.saveGState()
    ctx.scaleBy(x: size, y: size)
    switch kind {
    case .arrow:
        drawCursor(at: .zero, press: press, ctx: ctx)
    case .ball:
        // A pixel wheel, 11 cells across, lit from the top left.
        let cell = 2.0
        let radius = 5.5
        if glow > 0 {
            let light = CGGradient(
                colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                colors: [CGColor(srgbRed: 1, green: 0.95, blue: 0.85, alpha: 0.5 * glow), CGColor(gray: 1, alpha: 0)]
                    as CFArray, locations: [0, 1])!
            ctx.drawRadialGradient(
                light, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 34, options: [])
        }
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.3))
        ctx.fillEllipse(in: CGRect(x: -radius * cell + 1, y: -radius * cell + 3, width: 22, height: 22))
        for row in 0..<11 {
            for column in 0..<11 {
                let dx = Double(column) - 5
                let dy = Double(row) - 5
                let r = hypot(dx, dy)
                guard r < radius else { continue }
                let square = CGRect(x: dx * cell - cell / 2, y: dy * cell - cell / 2, width: cell, height: cell)
                if r > radius - 0.9 {
                    ctx.setFillColor(CGColor(srgbRed: 0.12, green: 0.1, blue: 0.16, alpha: 1))
                    ctx.fill(square)
                    continue
                }
                let turn = (atan2(dy, dx) / (2 * .pi) + spin).truncatingRemainder(dividingBy: 1) + 1
                let (red, green, blue) = huntBallColours[Int(turn * 6) % 6]
                let light = 1 + 0.22 * clamp01((-dx - dy) / 6) - 0.25 * clamp01((dx + dy) / 6)
                ctx.setFillColor(
                    CGColor(
                        srgbRed: min(1, red * light), green: min(1, green * light), blue: min(1, blue * light), alpha: 1
                    ))
                ctx.fill(square)
            }
        }
        // The shine.
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.85))
        ctx.fill(CGRect(x: -3 * cell - cell / 2, y: -3 * cell - cell / 2, width: cell, height: cell))
    }
    ctx.restoreGState()
}

/// The cursor as this video draws it: as an arrow or the beach ball, at any size, on the desktop or over the
/// graded frame, where it keeps its colour.
struct HuntPointer: Layer {
    let kind: HuntPointerKind
    let at: CGPoint
    var size = 1.0
    var spin = 0.0
    var glow = 0.0
    var press = 0.0
    var depth: Depth = .front

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        ctx.saveGState()
        if depth == .screen {
            let view = cameraView(shot, t: t, screen: screen)
            let point = onScreen(at, shot: shot, t: t, screen: screen)
            ctx.translateBy(x: point.x, y: point.y)
            ctx.scaleBy(x: view.scale, y: view.scale)
        } else {
            ctx.translateBy(x: at.x, y: at.y)
        }
        drawHuntPointer(kind, size: size, spin: spin, glow: glow, press: press, ctx: ctx)
        ctx.restoreGState()
    }
}

/// The beach ball's spin, in turns, which keeps going whatever else has frozen.
func huntSpin(_ t: Double) -> Double { -t * 1.6 }

// MARK: - The Dock

/// The 3 apps' icons for the Force Quit window, cut from the screenshot, by the left edge of each icon.
let huntApps = [12.0, 78.0, 144.0]
let huntIconSize = 50.0
let huntIconTop = 771.0
let huntIcons = huntApps.map {
    desktop.cropping(
        to: CGRect(
            x: $0 * pixelsPerPoint, y: huntIconTop * pixelsPerPoint, width: huntIconSize * pixelsPerPoint,
            height: huntIconSize * pixelsPerPoint))!
}
/// The Dock round the Trash, drawn again in front of him so he can hide behind it.
let huntTrashFront = desktop.cropping(
    to: CGRect(
        x: 150 * pixelsPerPoint, y: ground * pixelsPerPoint, width: 160 * pixelsPerPoint, height: 82 * pixelsPerPoint))!

// MARK: - The cold open

/// How far the cursor has dodged a swat landing at `hit`. It moves a tenth of a second early, so it is always just
/// ahead of the paw, then keeps going.
func huntDodge(_ t: Double, _ hit: Double) -> Double {
    let age = t - hit
    if age < -0.1 { return 0 }
    if age < 0 { return 14 * (age + 0.1) / 0.1 }
    return 14 + 22 * (1 - exp(-age * 8))
}

/// The swat pose for any of `hits` whose clip is playing at `t`, the latest first.
func huntSwat(_ t: Double, _ hits: [Double]) -> Pose? {
    for hit in hits.reversed() {
        // A millisecond in, so rounding never shows the frame before the hit on the hit.
        if let frame = clipFrame(swatClip.0, swatClip.1, t - hit + swatHitsAfter + 0.001) {
            return Pose(animation: "swat-right", frame: frame)
        }
    }
    return nil
}

/// The way the cursor dodges each swat of the cold open, and the loop's, as a direction.
let huntDodgeWays = [
    CGPoint(x: 0.7, y: -0.7), CGPoint(x: 0.2, y: -1), CGPoint(x: 1, y: -0.2), CGPoint(x: 0.6, y: -0.8),
    CGPoint(x: 0.9, y: 0.4),
]

/// 0 to 2 s. A swat on frame 0 and on every beat after, each in a new shot, and each a pixel short.
func huntColdOpen(_ t: Double) -> Shot {
    let cue = HuntCue.self
    var shot = Shot()
    let index = cue.swats.lastIndex(where: { $0 <= t }) ?? 0
    var point = huntTarget
    for (i, hit) in cue.swats.enumerated() {
        let next = i + 1 < cue.swats.count ? cue.swats[i + 1] : cue.wide + 0.5
        // It drifts back for the next swat, then dodges again.
        let back = easeInOut(clamp01((t - max(next - 0.3, hit + 0.1)) / 0.2))
        let d = huntDodge(t, hit) * (1 - back)
        point.x += huntDodgeWays[i].x * d
        point.y += huntDodgeWays[i].y * d
    }
    shot.cursor = point
    shot.pose = huntSwat(t, cue.swats) ?? Pose(eyes: eyes(lookingAt: point, catX: home))
    let cut = cue.swats[min(index, 3)]
    shot.camera = huntOpenCameras[min(index, 3)]
    shot.camera.zoom += punch(t, cut, 0.12) + punch(t, cue.swats[4], 0.08)
    shot.shake = cue.swats.map { shake(t, $0, 20) }.reduce(0, +)
    return shot
}

// MARK: - The taunt and the ambush

/// The cursor's size as macOS grows it while it shakes, and shrinks it back.
func huntCursorSize(_ t: Double) -> Double {
    let cue = HuntCue.self
    let grow = easeOut(clamp01((t - cue.shake - 0.1) / (cue.grown - cue.shake - 0.1)))
    let shrink = easeIn(clamp01((t - cue.shrink) / 0.25))
    return 1 + 4 * grow * (1 - shrink)
}

/// 2 to 4 s. A snap out to the whole Dock, with the cursor parked across from him. It shakes, grows huge and
/// shrinks back, and his ears go flat.
func huntTaunt(_ t: Double) -> Shot {
    let cue = HuntCue.self
    var shot = Shot()
    let snap = easeOut(clamp01((t - cue.wide) / 0.15))
    var camera = huntBlend(huntOpenCameras[3], huntWide, snap)
    let push = ramp(t, cue.shake, cue.duck, 0, 1)
    camera.zoom += 0.2 * push
    camera.middle! += 30 * push
    shot.camera = camera
    shot.shake = shake(t, cue.wide, 14)

    let shaking = clamp01((t - cue.shake) / 0.1) * (1 - clamp01((t - 3.55) / 0.15))
    let park = CGPoint(x: 300 + 26 * sin(2 * .pi * 4 * (t - cue.shake)) * shaking, y: 590)
    shot.add(HuntPointer(kind: .arrow, at: park, size: huntCursorSize(t)))

    if t < cue.shake {
        shot.pose = Pose(animation: "crouch")
    } else {
        // Ears flat, and the tail flicking on every beat.
        let flick = Int((t - cue.shake) / Score.beat) % 2
        shot.pose = Pose(animation: "sit", eyes: .named("fed-up"), sprite: "cat-ginger-flat-sit-\(flick)")
    }
    return shot
}

/// 4 to 6 s. He ducks behind the Trash. The cursor drifts over, he springs out swatting, and it dodges.
func huntAmbush(_ t: Double) -> Shot {
    let cue = HuntCue.self
    var shot = Shot()
    shot.camera = huntAmbushCamera
    shot.camera.zoom += punch(t, cue.ambushSwat, 0.1)
    shot.shake = shake(t, cue.ambushSwat, 18)
    let hide = -14.0
    let sink = easeIn(clamp01((t - cue.duck) / 0.2))
    let rise = easeOut(clamp01((t - cue.spring) / 0.12))
    let settle = easeInOut(clamp01((t - cue.ambushSwat - 0.05) / 0.3))
    let lift = hide * sink * (1 - rise) + 5 * rise * (1 - settle)

    var cursor = path(
        [
            Key(cue.duck, 300, 590), Key(cue.spring - 0.1, huntTarget.x, huntTarget.y - 20),
            Key(cue.ambushSwat - 0.08, huntTarget.x, huntTarget.y - 20),
            Key(cue.ambushSwat + 0.3, 400, 540, easeOut),
        ], t)
    // A nervous wobble while it hovers.
    if t < cue.spring { cursor.x += 1.5 * sin(t * 40) }
    shot.cursor = cursor

    if let swat = huntSwat(t, [cue.ambushSwat]) {
        shot.pose = swat
    } else if t < cue.ambushSwat {
        shot.pose = Pose(animation: "crouch")
    } else {
        shot.pose = Pose(eyes: .named("fed-up"))
    }
    shot.pose.lift = lift
    // The Dock round the Trash, in front of him, so he is hidden below its top edge.
    shot.draw(.front) { ctx in
        drawImage(huntTrashFront, in: CGRect(x: 150, y: ground, width: 160, height: 82), ctx: ctx)
    }
    return shot
}

// MARK: - The pounce and the crash

/// 6 to 8 s. He turns to the cursor over the Dock's apps, wiggles, and leaps. It zips away before he lands.
func huntPounce(_ t: Double) -> Shot {
    let cue = HuntCue.self
    var shot = Shot()
    let push = ramp(t, cue.wiggle, cue.leap, 0, 1)
    var camera = huntPounceCamera
    camera.zoom += 0.25 * push
    camera.x -= 20 * push
    camera.x -= 50 * ramp(t, cue.leap, cue.crash, 0, 1)
    shot.camera = camera

    let hover = CGPoint(x: 112 + 6 * sin(t * 5), y: 650 + 4 * cos(t * 7))
    shot.cursor = path(
        [
            Key(cue.pounce, 400, 540), Key(cue.pounce + 0.4, hover.x, hover.y, easeOut), Key(7.62, hover.x, hover.y),
            Key(7.82, -30, 470, easeIn),
        ], t)

    if t < cue.wiggle {
        shot.pose = Pose(animation: "crouch", flipped: true)
    } else if t < cue.leap {
        // The wiggle: shifting side to side on every 16th.
        let step = Int((t - cue.wiggle) / 0.125)
        shot.pose = Pose(animation: "crouch", frame: step % 2, flipped: true, offsetX: step % 2 == 0 ? -1 : 1)
    } else {
        let u = clamp01((t - cue.leap) / (cue.crash - cue.leap))
        shot.catX = lerp(home, huntCrashX, easeInOut(u))
        shot.pose = Pose(animation: "leap", flipped: true, lift: 18 * sin(.pi * u))
    }
    return shot
}

/// 8 to 10 s. He crashes face first into the Dock, then sits up, fed up, and the cursor peeks back in. He turns to it,
/// then narrows his eyes, while the colour drains and the bars slide in for the standoff.
func huntCrash(_ t: Double) -> Shot {
    let cue = HuntCue.self
    var shot = Shot()
    shot.catX = huntCrashX
    if t < cue.peek {
        shot.camera = huntCrashWide
        shot.shake = shake(t, cue.crash, 30)
        shot.pose = Pose(animation: "stretch", flipped: true)
        shot.add(Dust(at: CGPoint(x: huntCrashX + 40, y: ground), age: t - cue.crash, seed: 3))
        shot.add(Dust(at: CGPoint(x: huntCrashX + 90, y: ground), age: t - cue.crash, seed: 8))
    } else {
        let u = easeInOut(clamp01((t - cue.glare) / (cue.standoff - cue.glare)))
        shot.camera = huntPeekCamera
        shot.camera.zoom = lerp(huntPeekCamera.zoom, 3.0, u) + punch(t, cue.peek, 0.05) + punch(t, cue.narrow, 0.15)
        if t >= 8.6 {
            shot.cursor = path([Key(8.6, 230, 560), Key(8.85, 142, 598, easeOut)], t)
            shot.cursor!.x += 2 * sin(t * 30)
        }
        let glance: Eyes =
            t >= cue.glare && t < cue.narrow ? eyes(lookingAt: shot.cursor, catX: huntCrashX) : .named("fed-up")
        shot.pose = Pose(flipped: true, eyes: glance, lift: hop(t - cue.peek, height: 2))
        shot.look = Look(
            grade: Grade.mix(Grade(), huntWestern, u), bloom: 0.15 * u, grain: 0.1 * u, vignette: lerp(1, 1.4, u))
        shot.add(HuntBars(size: huntBarSize(t)))
    }
    return shot
}

// MARK: - The standoff

/// The standoff's grade: cold, drained and hard.
let huntWestern = Grade(
    gain: (0.95, 1.0, 1.07), lift: (0.0, 0.01, 0.03), saturation: 0.42, contrast: 1.24, exposure: -0.1)
/// The hush: nearly black, so only the pointer, drawn after the grade, shines.
let huntDark = Grade(gain: (0.9, 0.95, 1.1), lift: (0, 0, 0.01), saturation: 0.3, contrast: 1.3, exposure: -2.4)
/// The catch: every colour back, and more.
let huntBright = Grade(gain: (1.02, 1.0, 0.98), lift: (0.01, 0.01, 0.015), saturation: 1.25, contrast: 1.1)

/// Black bars at the top and bottom: slid in with the glare, gone with the catch.
struct HuntBars: Layer {
    let top: Double
    let bottom: Double
    var depth: Depth { .screen }

    init(size: Double) {
        top = size
        bottom = size
    }

    init(top: Double, bottom: Double) {
        self.top = top
        self.bottom = bottom
    }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        if top > 0.5 { ctx.fill(CGRect(x: 0, y: 0, width: width, height: top)) }
        if bottom > 0.5 { ctx.fill(CGRect(x: 0, y: height - bottom, width: width, height: bottom)) }
    }
}

func huntBarSize(_ t: Double) -> Double {
    let glare = (t - HuntCue.glare) / (HuntCue.standoff - HuntCue.glare)
    return 210 * (easeInOut(clamp01(glare)) - easeIn(clamp01((t - HuntCue.drop) / 0.2)))
}

/// Which close-up each cut of the standoff shows.
enum HuntCloseUp {
    case eyes, cursor
}

let huntCloseUps: [HuntCloseUp] = [.cursor, .eyes, .cursor, .eyes, .cursor, .eyes, .cursor, .eyes]

/// How far the push in on his eyes has got: 0 as the glare starts, 1 as the hush starts.
func huntPushIn(_ t: Double) -> Double {
    clamp01((t - HuntCue.glare) / (HuntCue.hush - HuntCue.glare))
}

/// A standoff shot of him, by how far the push in has got: his face and chest at first, then closer each cut, with
/// the bars closing in until only a strip of his eyes is left. The eyes rise once the caption has gone, clear of
/// TikTok's buttons on the right.
func huntEyeShot(_ progress: Double) -> (camera: Camera, bars: HuntBars) {
    let p = clamp01(progress)
    let zoom = 2.6 * pow(7.0 / 2.6, pow(p, 1.6))
    let eyeLine = lerp(900, 615, easeInOut(clamp01((p - 0.5) / 0.35)))
    let middle = huntEyes.y + (height / 2 - eyeLine) * screen.height / (height * zoom)
    let strip = lerp(1700, 340, p * p)
    let bars = HuntBars(top: max(210, eyeLine - strip / 2), bottom: max(210, height - eyeLine - strip / 2))
    return (huntCamera(huntEyes.x, middle, zoom), bars)
}

/// 10 to 13 s. Close-ups that cut faster and faster between the cursor's twitching tip and his narrowed eyes. Each
/// shot of him is closer on his eyes, and creeps in as it runs.
func huntStandoff(_ t: Double) -> Shot {
    let cue = HuntCue.self
    var shot = Shot()
    shot.pose = Pose(eyes: .named("fed-up"))
    let index = cue.cuts.lastIndex(where: { $0 <= t }) ?? 0
    // The tip twitches a point or 2 on each cut.
    let twitch = CGPoint(x: (hash(index * 13) - 0.5) * 3, y: (hash(index * 29) - 0.5) * 3)
    let tip = CGPoint(x: huntStandoffPoint.x + twitch.x, y: huntStandoffPoint.y + twitch.y)
    shot.add(HuntPointer(kind: .arrow, at: tip))

    var look = Look(grade: huntWestern, bloom: 0.15, grain: 0.1, vignette: 1.4)
    var bars = HuntBars(size: huntBarSize(t))
    switch huntCloseUps[index] {
    case .eyes:
        (shot.camera, bars) = huntEyeShot(huntPushIn(t))
        look.backgroundBlur = 8
    case .cursor:
        shot.camera = huntCursorCamera
        look.backgroundBlur = 8
    }
    shot.camera.zoom += punch(t, cue.cuts[index], 0.06 * shot.camera.zoom)
    shot.shake = shake(t, cue.standoff, 12)
    shot.look = look
    shot.add(bars)
    return shot
}

// MARK: - The hush and the catch

/// Where he is through the leap and the catch, and how high: easing into the ball in slow motion through the hush,
/// held on contact, then a fast drop onto the Dock.
func huntLeapPlace(_ t: Double) -> (x: Double, lift: Double) {
    let cue = HuntCue.self
    let contact = (x: 256.0, lift: 22.0)
    if t < cue.drop {
        let u = sin(.pi / 2 * clamp01((t - cue.launch) / (cue.drop - cue.launch)))
        return (lerp(home, contact.x, u), contact.lift * u)
    }
    let fall = easeIn(clamp01((t - cue.release) / (cue.land - cue.release)))
    return (lerp(contact.x, huntLandX, fall), contact.lift * (1 - fall))
}

/// 13 to 14 s. The hush: the cursor in the dark, his pupils going huge, and his leap at it in slow motion.
func huntHush(_ t: Double) -> Shot {
    let cue = HuntCue.self
    var shot = Shot()
    var look = Look(grade: huntDark, bloom: 0.4, grain: 0.12, vignette: 2)
    var bars = HuntBars(size: huntBarSize(t))
    let point = huntStandoffPoint
    switch t {
    case ..<cue.pupils:
        shot.camera = huntCursorCamera
        look.backgroundBlur = 8
        shot.pose = Pose(eyes: .named("fed-up"))
    case ..<cue.launch:
        (shot.camera, bars) = huntEyeShot(1)
        shot.camera.zoom += punch(t, cue.pupils, 0.4)
        look.grade.exposure = -0.4
        look.backgroundBlur = 8
        shot.pose = Pose(eyes: .named("hunting"))
    default:
        shot.camera = huntCatchCamera
        let place = huntLeapPlace(t)
        shot.catX = place.x
        shot.pose = Pose(animation: "leap", lift: place.lift)
        look.grade.exposure = -1.3
    }
    shot.add(HuntPointer(kind: .arrow, at: point, depth: .screen))
    shot.look = look
    shot.add(bars)
    return shot
}

/// Where the ball is from the catch on: at his head as he grabs it, then at his chest as he lands.
func huntBallPlace(_ t: Double) -> CGPoint {
    let caught = CGPoint(x: huntStandoffPoint.x + 5, y: huntStandoffPoint.y + 8)
    let hug = CGPoint(x: huntLandX + 64, y: ground - 30)
    return lerp(caught, hug, easeIn(clamp01((t - HuntCue.release) / (HuntCue.land - HuntCue.release))))
}

/// 14 to 15 s. The catch on the drop: the cursor turns into the beach ball in his paws, with a held frame, a flash
/// and every colour back. He lands hugging the ball and purrs.
func huntCatch(_ t: Double, ballOnTop: Bool = false, spinAt: Double? = nil, ball: Bool = true) -> Shot {
    let cue = HuntCue.self
    var shot = Shot()
    shot.camera = huntCatchCamera
    shot.camera.zoom += punch(t, cue.drop, 0.25)
    shot.shake = shake(t, cue.drop, 30) + shake(t, cue.land, 10)
    shot.flash = t >= cue.drop ? 0.6 * exp(-(t - cue.drop) * 9) : 0
    let place = huntLeapPlace(t)
    shot.catX = place.x
    if t < cue.land {
        shot.pose = Pose(animation: "leap", lift: place.lift)
    } else {
        let since = t - cue.land
        shot.pose = Pose(eyes: .named("happy"), effects: since > 0.1 ? ["purr"] : [], lift: hop(since, height: 2))
        shot.pose.offsetX = since > 0.1 ? Int(t * 20) % 2 : 0
    }
    if t >= cue.land { shot.add(Dust(at: CGPoint(x: huntLandX + 64, y: ground), age: t - cue.land, seed: 5)) }
    if ball {
        shot.add(
            HuntPointer(
                kind: .ball, at: huntBallPlace(t),
                size: (t < cue.land ? 1 : 1.3) * easeOutBack(clamp01((t - cue.drop) / 0.12)),
                spin: huntSpin(spinAt ?? t), glow: t < cue.land ? 1 - clamp01((t - cue.drop) / 0.4) : 0,
                depth: ballOnTop ? .screen : .front))
    }
    shot.look = Look(grade: huntBright, bloom: 0.3, grain: 0.07)
    shot.add(HuntBars(size: huntBarSize(t)))
    return shot
}

// MARK: - The freeze

/// The Force Quit window once it has risen, in video pixels, and its button.
let huntForceQuitFrame = CGRect(x: 90, y: 490, width: 900, height: 560)
let huntForceQuitButton = CGRect(
    x: huntForceQuitFrame.maxX - 290, y: huntForceQuitFrame.maxY - 96, width: 260, height: 68)

/// Where a point in the frame, in video pixels, is on the desktop: the reverse of `onScreen`.
func huntOnDesktop(_ point: CGPoint, camera: Camera, t: Double) -> CGPoint {
    var shot = Shot()
    shot.camera = camera
    let view = cameraView(shot, t: t, screen: screen)
    return CGPoint(
        x: view.centre.x + (point.x - width / 2) / view.scale, y: view.centre.y + (point.y - height / 2) / view.scale)
}

/// Where the arrow clicks the Force Quit button, on the desktop, through the catch's camera.
func huntButtonPoint(_ t: Double) -> CGPoint {
    huntOnDesktop(CGPoint(x: huntForceQuitButton.midX - 30, y: huntForceQuitButton.midY), camera: huntCatchCamera, t: t)
}

/// The macOS Force Quit window, rising into the gap between the caption and him. `press` darkens the button as the
/// arrow clicks it.
func drawHuntForceQuit(rise: Double, press: Double = 0, ctx: CGContext) {
    guard rise > 0 else { return }
    let frame = huntForceQuitFrame.offsetBy(dx: 0, dy: 800 * (1 - rise))
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 18), blur: 50, color: CGColor(gray: 0, alpha: 0.45))
    ctx.setFillColor(CGColor(gray: 0.95, alpha: 1))
    ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 30, cornerHeight: 30, transform: nil))
    ctx.fillPath()
    ctx.restoreGState()

    let lights = [(1.0, 0.37, 0.34), (1.0, 0.74, 0.18), (0.16, 0.79, 0.25)]
    for (i, (red, green, blue)) in lights.enumerated() {
        ctx.setFillColor(CGColor(srgbRed: red, green: green, blue: blue, alpha: 1))
        ctx.fillEllipse(in: CGRect(x: frame.minX + 30 + Double(i) * 40, y: frame.minY + 26, width: 26, height: 26))
    }
    let (title, titleWidth) = installLine(
        "Force Quit Applications", size: 40, weight: .bold, colour: CGColor(gray: 0.15, alpha: 1))
    drawInstallLine(title, at: CGPoint(x: frame.midX - titleWidth / 2, y: frame.minY + 54), ctx: ctx)

    let list = CGRect(x: frame.minX + 30, y: frame.minY + 86, width: frame.width - 60, height: 340)
    ctx.setFillColor(CGColor(gray: 1, alpha: 1))
    ctx.addPath(CGPath(roundedRect: list, cornerWidth: 14, cornerHeight: 14, transform: nil))
    ctx.fillPath()
    let rows = ["Benjie (not responding)", "Xcode", "Music", "Messages"]
    for (i, name) in rows.enumerated() {
        let row = CGRect(x: list.minX + 8, y: list.minY + 8 + Double(i) * 81, width: list.width - 16, height: 78)
        if i == 0 {
            ctx.setFillColor(CGColor(srgbRed: 0.04, green: 0.45, blue: 0.95, alpha: 1))
            ctx.addPath(CGPath(roundedRect: row, cornerWidth: 10, cornerHeight: 10, transform: nil))
            ctx.fillPath()
            // His own face as the app's icon.
            ctx.saveGState()
            ctx.translateBy(x: row.minX + 8, y: row.minY + 2)
            ctx.scaleBy(x: 72 / 128, y: 72 / 128)
            ctx.translateBy(x: -home, y: -(ground - 128))
            drawCat(coat: .ginger, catX: home, pose: Pose(eyes: .named("happy")), t: 0, ctx: ctx)
            ctx.restoreGState()
        } else {
            ctx.saveGState()
            ctx.interpolationQuality = .high
            drawImage(huntIcons[i - 1], in: CGRect(x: row.minX + 12, y: row.minY + 8, width: 62, height: 62), ctx: ctx)
            ctx.restoreGState()
        }
        let colour = i == 0 ? CGColor(gray: 1, alpha: 1) : CGColor(gray: 0.12, alpha: 1)
        let (line, _) = installLine(name, size: 40, weight: i == 0 ? .semibold : .regular, colour: colour)
        drawInstallLine(line, at: CGPoint(x: row.minX + 96, y: row.minY + 53), ctx: ctx)
    }

    let button = huntForceQuitButton.offsetBy(dx: 0, dy: 800 * (1 - rise))
    let shade = 1 - 0.3 * press
    ctx.setFillColor(CGColor(srgbRed: 0.04 * shade, green: 0.45 * shade, blue: 0.95 * shade, alpha: 1))
    ctx.addPath(CGPath(roundedRect: button, cornerWidth: 14, cornerHeight: 14, transform: nil))
    ctx.fillPath()
    let (label, labelWidth) = installLine("Force Quit", size: 38, weight: .semibold, colour: CGColor(gray: 1, alpha: 1))
    drawInstallLine(label, at: CGPoint(x: button.midX - labelWidth / 2, y: button.minY + 47), ctx: ctx)
}

/// 15 to 18 s. The Mac hangs: the picture stutters, then holds, greyed out, while the ball spins on in his arms in
/// full colour. The Force Quit window comes up with him not responding. The ball turns back into the arrow, which
/// leaves him frozen, flies to the Force Quit button and clicks it.
func huntFreeze(_ t: Double) -> Shot {
    let cue = HuntCue.self
    let stuck =
        t < cue.held ? cue.freeze - 0.1 + (t - cue.freeze).truncatingRemainder(dividingBy: 0.1) : cue.freeze - 0.05
    var shot = huntCatch(stuck, ballOnTop: true, spinAt: t, ball: t < cue.escape)
    let grey = easeOut(clamp01((t - cue.freeze) / 0.4))
    shot.look?.grade = Grade.mix(huntBright, Grade.drained, grey)
    shot.look?.grain = 0.07
    // The ball is drawn after the grade, so it keeps its colour, and the window over everything.
    let rise = easeOut(clamp01((t - cue.forceQuit) / 0.25))
    let click = cue.recover - 0.12
    let press = t >= click ? 1.0 : 0.0
    shot.add(
        Drawing(depth: .screen) { ctx in
            drawHuntForceQuit(rise: rise, press: press, ctx: ctx)
        })
    if t >= cue.escape {
        let ball = huntBallPlace(stuck)
        let button = huntButtonPoint(t)
        var point = path(
            [
                Key(cue.escape, ball.x, ball.y), Key(cue.escape + 0.12, ball.x + 6, ball.y - 30, easeOut),
                Key(cue.hover, button.x, button.y, easeInOut),
            ], t)
        point.x += 3 * sin((t - cue.hover) * 9) * clamp01((t - cue.hover) / 0.1) * (1 - press)
        let size = 1 + 0.6 * exp(-(t - cue.escape) * 20)
        shot.add(HuntPointer(kind: .arrow, at: point, size: size, press: press, depth: .screen))
    }
    return shot
}

// MARK: - The recovery and the loop

/// 18 to 20 s. The click force quits him: the Mac recovers in a flash and he is gone in a puff. He pops back in at
/// home, relaunched, while the arrow drifts over, then swoops back to frame 0's spot as the swat winds up, so the
/// loop lands it.
func huntRecover(_ t: Double) -> Shot {
    let cue = HuntCue.self
    var shot = Shot()
    let push = easeInOut(clamp01((t - cue.relaunch) / 1.3))
    shot.camera = huntBlend(huntCatchCamera, huntFrame0, push)
    shot.flash = 0.45 * exp(-(t - cue.recover) * 10)
    shot.catX = home
    shot.catHidden = t < cue.relaunch
    shot.add(Dust(at: CGPoint(x: huntLandX + 64, y: ground), age: t - cue.recover, seed: 11))
    shot.add(Dust(at: CGPoint(x: huntLandX + 40, y: ground - 40), age: t - cue.recover, seed: 4))
    if t >= cue.relaunch { shot.add(Dust(at: CGPoint(x: home + 64, y: ground), age: t - cue.relaunch, seed: 6)) }

    let button = huntButtonPoint(cue.recover)
    let hover = CGPoint(x: 384 + 10 * cos(t * 6), y: 562 + 8 * sin(t * 6))
    var point = path(
        [
            Key(cue.recover, button.x, button.y), Key(cue.recover + 0.15, button.x, button.y),
            Key(cue.relaunch + 0.2, hover.x, hover.y, easeInOut), Key(cue.swoop, hover.x, hover.y),
            Key(cue.swoop + 0.5, huntTarget.x, huntTarget.y),
        ], t)
    let d = huntDodge(t, duration)
    point.x += huntDodgeWays[0].x * d
    point.y += huntDodgeWays[0].y * d
    shot.cursor = point
    shot.cursorPress = 1 - clamp01((t - cue.recover) / 0.1)

    if let swat = huntSwat(t, [duration]) {
        shot.pose = swat
    } else {
        let surprised = t < cue.relaunch + 0.4
        shot.pose = Pose(
            eyes: eyes(lookingAt: point, catX: shot.catX), mouth: surprised ? "open" : nil,
            lift: hop(t - cue.relaunch, height: 4))
    }
    return shot
}

// MARK: - The edit

func huntScene(_ t: Double) -> Shot {
    let cue = HuntCue.self
    switch t {
    case ..<cue.wide: return huntColdOpen(t)
    case ..<cue.duck: return huntTaunt(t)
    case ..<cue.pounce: return huntAmbush(t)
    case ..<cue.crash: return huntPounce(t)
    case ..<cue.standoff: return huntCrash(t)
    case ..<cue.hush: return huntStandoff(t)
    case ..<cue.drop: return huntHush(t)
    case ..<cue.freeze: return huntCatch(t)
    case ..<cue.recover: return huntFreeze(t)
    default: return huntRecover(t)
    }
}

/// The captions, each up until the next. An empty one clears the screen.
let huntCaptions: [(Double, String)] = [
    (0, "19 days.\n*0 catches.*"),
    (HuntCue.shake, "it's *personal* now"),
    (HuntCue.pounce, ""),
    (HuntCue.standoff, "*one* more try"),
    (11.5, ""),
    (HuntCue.drop, "*GOT IT*"),
    (HuntCue.forceQuit, "*worth it*"),
    (HuntCue.recover, "what should he\n*hunt next?*"),
]

#endif

// MARK: - Sound

#if SOUND

/// The theme, thinned to bass and chords over the glare for the standoff, stuck on its last 16th note while the Mac hangs, then
/// silent until it recovers on the turnaround.
func huntMusic(_ parts: Set<Part>) -> Track {
    let cue = HuntCue.self
    let out = Track(seconds: duration)
    let slice = Score.beat / 4
    let cuts = [cue.hush, cue.freeze, cue.forceQuit, cue.recover]
    for part in parts {
        let theme = music([part])
        let thinned = part == .drums || part == .melody
        for i in 0..<out.samples.count {
            let t = Double(i) / sampleRate
            var x: Double
            switch t {
            case cue.glare..<cue.hush where thinned:
                let u = clamp01((t - cue.glare) / (cue.standoff - cue.glare))
                x = tuneupRead(theme, t) * (1 - u * u * (3 - 2 * u))
            case cue.freeze..<cue.forceQuit:
                let into = (t - cue.freeze).truncatingRemainder(dividingBy: slice)
                x = tuneupRead(theme, cue.freeze - slice + into) * clamp01(min(into, slice - into) / 0.003)
            case cue.forceQuit..<cue.recover: x = 0
            default: x = tuneupRead(theme, t)
            }
            // A few milliseconds' fade either side of each cut, so the jumps do not click.
            let edge = cuts.map { clamp01(abs(t - $0) / 0.004) }.min() ?? 1
            out.samples[i] += Float(x * edge)
        }
    }
    return out
}

extension Effects {
    /// A low thud, for landings and the bars.
    func huntThump(_ at: Double, gain: Double) {
        track.add(at: at, length: 0.3, gain: gain, glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
        tick(at, gain: 0.3 * gain)
    }

    /// A low, twangy guitar note for the glare, as a western's standoff has, with a quieter echo.
    func huntTwang(_ at: Double, gain: Double) {
        for (delay, level) in [(0.0, 1.0), (0.25, 0.35)] {
            var phase = 0.0
            var filter = LowPass()
            track.add(at: at + delay, length: 1.6, gain: gain * level) { u in
                let f = midi(40) * (1 + 0.012 * sin(2 * .pi * 5.5 * u) * min(1, u * 2))
                phase += f / sampleRate
                let saw = 2 * (phase - floor(phase)) - 1
                return filter(saw, cutoff: 300 + 2600 * exp(-u * 6)) * min(1, u * 400) * exp(-u * 2.2)
            }
        }
    }

    /// A soft triangle note sliding from one pitch to another.
    func huntSlide(_ at: Double, from: Double, to: Double, length: Double, gain: Double) {
        var phase = 0.0
        track.add(at: at, length: length, gain: gain) { u in
            let f = from * pow(to / from, min(1, u / length))
            phase += f / sampleRate
            return triangle(phase) * min(1, u * 300) * sin(.pi * min(1, u / length))
        }
    }

    /// The hunt video's sound effects.
    func hunt() {
        let cue = HuntCue.self
        for hit in cue.swats + [cue.ambushSwat, duration] { swipe(hit) }
        huntThump(cue.wide, gain: 0.5)
        // The cursor shaking, then growing and shrinking back.
        for i in 0..<5 { tick(cue.shake + Double(i) * 0.25, gain: 0.14) }
        huntSlide(cue.shake + 0.1, from: 220, to: 880, length: 0.65, gain: 0.16)
        huntSlide(cue.shrink, from: 880, to: 330, length: 0.25, gain: 0.1)
        huntThump(cue.duck, gain: 0.25)
        for i in 0..<8 { tick(cue.wiggle + Double(i) * 0.125, gain: 0.1) }
        blip(cue.leap, 79, gain: 0.12)
        huntThump(cue.crash, gain: 1.0)
        // The glare: his eyes flick to the cursor, then narrow on a twang. Then a pocket watch's tick on every cut.
        blip(cue.glare, 88, gain: 0.06)
        huntTwang(cue.narrow, gain: 0.35)
        for at in cue.cuts {
            tick(at, gain: 0.32)
            blip(at, 96, gain: 0.035)
        }
        // His pupils, then the beach ball whirring as he catches it.
        blip(cue.pupils, 93, gain: 0.08)
        track.add(at: cue.drop, length: 0.8, gain: 0.05) { u in
            sin(2 * .pi * 1250 * u) * (0.6 + 0.4 * sin(2 * .pi * 18 * u)) * min(1, u * 40) * (1 - u / 0.8)
        }
        // The catch.
        huntThump(cue.drop, gain: 1.0)
        swipe(cue.drop, gain: 0.6)
        huntThump(cue.land, gain: 0.35)
        purr(cue.land + 0.1)
        // The Force Quit window's alert: 2 low notes.
        blip(cue.forceQuit, 69, gain: 0.12)
        blip(cue.forceQuit + 0.12, 64, gain: 0.12)
        // The arrow squirting out of the ball, its click on Force Quit, him gone in a puff, and back.
        huntSlide(cue.escape, from: 500, to: 1500, length: 0.2, gain: 0.1)
        click(cue.recover - 0.12)
        whoosh(cue.recover, length: 0.3, gain: 0.3)
        pop(cue.recover, 0.7)
        pop(cue.relaunch, 1.3)
        tick(cue.swoop, gain: 0.12)
    }
}

#endif
