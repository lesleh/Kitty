// The dangle video, made 2026-12-05: the cat hangs from the cursor by the scruff and swings, legs and tail a
// beat behind. A rewind shows how picking it up used to look (a rigid sitting cat sliding about like furniture),
// then the fix: the physics rods and the 35 dangling frames. On the drop she is swung across the Dock, put
// down, and swats the cursor. The cursor picks her up again, and its swing leads back into the first frame.
//
// The cues are for the picture and the sound. The rest is built into one of them: the picture with
// -D PICTURE and the sound with -D SOUND. The picture build also compiles the app's Kitty/Engine/Dangle.swift,
// so every swing is the app's own physics. The thud comes from 2026-12-04-mouse.swift and the rewind lines
// from 2026-12-04-glowup.swift.

import Foundation

#if PICTURE
import CoreGraphics
#endif

/// The cat hangs from the cursor by the scruff and swings, then a rewind shows how stiff it used to be, and
/// the drop swings it across the Dock.
struct DangleVideo: Video {
    let name = "dangle"
    #if PICTURE
    func scene(_ t: Double) -> Shot { dangleScene(t) }
    var captions: [(Double, String)] { dangleCaptions }
    var pixelCaptions: PixelCaptions? { danglePixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.dangle() }
    #endif
}

/// When things happen in the dangle video.
enum DangleCue {
    /// The cursor swings the hanging cat left and right, turning on every beat, right up to the rewind.
    static let hookSwings = [0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5]
    static let getIt = 2.0
    /// The picture rewinds to how it used to be.
    static let rewind = 4.0
    /// The old cat is picked up, lifted, then swung the same way, turning on every beat.
    static let oldPickUp = 4.5
    static let oldSwings = [5.0, 5.5, 6.0, 6.5, 7.0]
    static let furniture = 6.0
    /// Back to the dangle, with the physics rods drawn over it.
    static let physics = 8.0
    /// The 35 dangling frames fan out, a column a half-beat.
    static let frames = 10.5
    static let lift = Music.breakdown
    static let drop = Music.drop
    static let dropSwings = [14.5, 15.0, 15.5]
    /// Lowered onto the Dock and let go. She sulks, as the app's cat does.
    static let putDown = 16.0
    /// The cursor moves off beside her, and she swats it at once: the paw hits on the beat.
    static let grudge = 16.5
    static let question = 17.0
    /// The cursor picks her up again and winds up the swing that frame 0 is in the middle of.
    static let pickUpAgain = 18.5
}

// MARK: - Picture

#if PICTURE

/// The cat in the video, old and new.
let dangleCoat = Coat.calico

/// How the cursor moves the hanging cat: where its tip is, in screen points, y pointing down. A swing turns on
/// every beat. Every part joins the next with no jump, and the end leads into the start.
enum DangleHand {
    /// The middle of the swing, and how high the cursor holds the cat: its feet 30 points above the Dock, or on it.
    static let middle = 250.0
    static let hanging = 623.0
    static let lifted = 583.0
    static let onTheDock = 653.0
    /// When the wind-up into frame 0 starts, once she is lifted off the Dock.
    static let windUp = DangleCue.pickUpAgain + 0.3

    /// Between the put-down and the pick-up: off beside her, knocked away by the swat, then back down onto her
    /// scruff from straight above, over her face, where a cat does not swat.
    static let afterPutDown = [
        Key(DangleCue.putDown, middle, onTheDock),
        Key(DangleCue.grudge - swatHitsAfter, middle + 78, 674, easeOut),
        Key(DangleCue.grudge, middle + 82, 672),
        Key(DangleCue.grudge + 0.25, middle + 270, 540, easeOut),
        Key(17.75, middle, 460),
        Key(18.3, middle, onTheDock),
    ]

    /// Left and right of `centre` by `amplitude`, at the left end on each whole second.
    static func swing(_ t: Double, centre: Double, amplitude: Double) -> Double {
        centre - amplitude * cos(2 * .pi * t)
    }

    /// The hook's swing, which the wind-up leads into. It runs 0.2 seconds behind the beat, so the body is at
    /// the top of its swing on frame 0.
    static func hook(_ t: Double, amplitude: Double = 66) -> Double {
        swing(t - 0.2, centre: middle, amplitude: amplitude)
    }

    static func at(_ t: Double) -> CGPoint {
        switch t {
        case ..<DangleCue.rewind:
            return CGPoint(x: hook(t), y: hanging)
        case ..<7.0:
            return CGPoint(x: hook(DangleCue.rewind), y: hanging)
        case ..<DangleCue.physics:
            // Out of sight behind the old cat: across to the start of the gentle swing.
            return CGPoint(x: lerp(hook(DangleCue.rewind), middle - 60, easeInOut(t - 7)), y: hanging)
        case ..<11.5:
            return CGPoint(x: swing(t, centre: middle - 25, amplitude: 35), y: hanging)
        case ..<DangleCue.lift:
            return CGPoint(x: middle + 10, y: hanging)
        case ..<DangleCue.drop:
            // Lifted straight up, then across to the left end of the drop's swing.
            let u = easeInOut(clamp01(t - DangleCue.lift))
            return CGPoint(x: lerp(middle + 10, middle - 70, u), y: lerp(hanging, lifted, u))
        case ..<15.5:
            return CGPoint(x: swing(t, centre: middle, amplitude: 70), y: lifted)
        case ..<DangleCue.putDown:
            // From the right end of the last swing, down onto the Dock.
            let u = easeInOut((t - 15.5) / (DangleCue.putDown - 15.5))
            return CGPoint(x: lerp(middle + 70, middle, u), y: lerp(lifted, onTheDock, u))
        case ..<DangleCue.pickUpAgain:
            return path(afterPutDown, t)
        case ..<windUp:
            return CGPoint(x: middle, y: lerp(onTheDock, hanging, easeInOut((t - DangleCue.pickUpAgain) / 0.3)))
        default:
            return CGPoint(x: hook(t, amplitude: 66 * clamp01((t - windUp) / 0.5)), y: hanging)
        }
    }
}

/// The dangling frames as the app's Held picks them, with the numbers in Cat.dangling in
/// Kitty/Pets/Cat/Cat.swift: 2 leans and 3 swings each way, each step standing for 12 and 20 degrees.
enum DangleFrames {
    static let leans = 2
    static let swings = 3
    static let leanStep = 12 * Double.pi / 180
    static let swingStep = 20 * Double.pi / 180

    static func index(lean: Int, swing: Int) -> Int { (lean + leans) * (2 * swings + 1) + swing + swings }
}

/// One video frame of the swing: the physics' angles, and the dangling frame they pick.
struct DangleState {
    let body: Double
    let limbs: Double
    let lean: Int
    let swing: Int
    var frame: Int { DangleFrames.index(lean: lean, swing: swing) }
}

/// The video's frame rate, which the physics ticks at, as the app ticks at 30 a second.
let dangleFPS = 30.0

/// The app's physics, run once over the whole video a tick a frame, as the app runs it. Each pick-up starts it
/// afresh, as the app does. It starts early, on the last pick-up, so frame 0 is in the swing the end winds up.
let dangleStates: [DangleState] = {
    let pickUp = Int((DangleCue.pickUpAgain * dangleFPS).rounded())
    let preRoll = Int(duration * dangleFPS) - pickUp
    func hand(_ n: Int) -> CGPoint {
        let t = Double(n) / dangleFPS
        let p = DangleHand.at(t < 0 ? t + duration : t)
        // The app's physics has y pointing up.
        return CGPoint(x: p.x, y: -p.y)
    }
    var dangle = Dangle(hand: hand(-preRoll))
    var states: [DangleState] = []
    for n in -preRoll..<Int(duration * dangleFPS) {
        if n == pickUp { dangle = Dangle(hand: hand(n)) }
        dangle.update(hand: hand(n), elapsed: 1 / dangleFPS)
        let body = Double(dangle.bodyAngle)
        let limbs = Double(dangle.limbAngle)
        guard n >= 0 else { continue }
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

func dangleState(_ t: Double) -> DangleState {
    dangleStates[min(dangleStates.count - 1, max(0, Int((t * dangleFPS).rounded())))]
}

/// The camera on the swing: close, with the Dock in view. It follows the cursor halfway, so the swing shows.
func swingCamera(following hand: CGPoint) -> Camera {
    Camera(x: lerp(DangleHand.middle, hand.x, 0.5), zoom: 2.1, feet: 1350, below: 30)
}
/// Pulled back for the grid of frames, with the cat low under it.
let gridZoom = 1.7
let gridFeet = 1760.0

/// The hanging cat, its scruff on the cursor's tip, and the cursor.
func hangingShot(_ t: Double) -> Shot {
    var shot = Shot(coat: dangleCoat)
    let hand = DangleHand.at(t)
    let state = dangleState(t)
    // The scruff is sprite pixel (16, 6). Frame tops sit 32 pixels above the ground.
    shot.catX = hand.x - 16.5 * spritePixel
    let frameTop = hand.y - 6.5 * spritePixel
    shot.pose = Pose(
        animation: "dangle", frame: state.frame, eyes: .named("fed-up"),
        lift: (ground - 32 * spritePixel - frameTop) / spritePixel)
    shot.cursor = hand
    shot.camera = swingCamera(following: hand)
    return shot
}

/// 0 to 4 s. The hook: swinging on every beat, all the way to the rewind.
func dangleHook(_ t: Double) -> Shot {
    var shot = hangingShot(t)
    shot.shake = shake(t, 0, 18)
    shot.camera.zoom += punch(t, 0, 0.1)
    for at in DangleCue.hookSwings { shot.camera.zoom += punch(t, at, 0.04) }
    return shot
}

/// 4 to 4.5 s. The hook again, backwards and fast, with rewind lines.
func dangleRewinding(_ t: Double) -> Shot {
    let since = t - DangleCue.rewind
    var shot = dangleHook(DangleCue.rewind - since * 8)
    shot.shake = 0
    shot.night = 0.25 * (0.5 + 0.5 * sin(since * 70))
    shot.draw(.screen) { ctx in drawRewind(age: since, ctx: ctx) }
    return shot
}

/// Where the old cat is grabbed: its body, from the left edge of its frame and the ground.
let oldGrab = CGPoint(x: 64, y: -50)

/// 4.5 to 8 s. How it used to be: picked up by the body, it stays sitting, rigid, staring at the cursor.
func dangleFurniture(_ t: Double) -> Shot {
    var shot = Shot(coat: dangleCoat)
    let start = CGPoint(x: home + oldGrab.x, y: ground + oldGrab.y)
    let lifted = DangleHand.swing(DangleCue.oldSwings[0], centre: DangleHand.middle, amplitude: 60)
    let hand: CGPoint
    switch t {
    case ..<DangleCue.oldPickUp: hand = start
    case ..<DangleCue.oldSwings[0]:
        hand = path([Key(DangleCue.oldPickUp, start.x, start.y), Key(DangleCue.oldSwings[0], lifted, 655)], t)
    case ..<DangleCue.oldSwings[4]:
        hand = CGPoint(x: DangleHand.swing(t, centre: DangleHand.middle, amplitude: 60), y: 655)
    default: hand = CGPoint(x: DangleHand.middle - 60, y: 655)
    }
    shot.cursor = hand
    clicks([DangleCue.oldPickUp], at: hand, t, into: &shot)
    shot.catX = hand.x - oldGrab.x
    let lift = (ground + oldGrab.y - hand.y) / spritePixel
    // The app's sitting frame, with its shadow drawn in the window's bottom row, so the shadow flies with it.
    shot.pose = Pose(
        animation: "drawn", eyes: .named("hunting"), lift: lift, sprite: "cat-\(dangleCoat.rawValue)-sit-0")
    let catX = shot.catX
    shot.draw(.desktop) { ctx in
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
        ctx.fill(
            CGRect(
                x: catX + 6 * spritePixel, y: ground - (1 + lift) * spritePixel, width: 24 * spritePixel,
                height: spritePixel))
    }
    shot.camera = swingCamera(following: hand)
    for at in DangleCue.oldSwings { shot.shake += shake(t, at, 6) }
    return shot
}

let rodColour = CGColor(srgbRed: 0.96, green: 0.42, blue: 0.0, alpha: 0.95)

/// Where the rods' weights are at `t`, drawn `grow` of their full length: the hips, and the feet.
func rodWeights(_ t: Double, grow: Double = 1) -> (hand: CGPoint, hips: CGPoint, feet: CGPoint) {
    let hand = DangleHand.at(t)
    let state = dangleState(t)
    let hips = CGPoint(x: hand.x + 78 * sin(state.body) * grow, y: hand.y + 78 * cos(state.body) * grow)
    let feet = CGPoint(x: hips.x + 26 * sin(state.limbs) * grow, y: hips.y + 26 * cos(state.limbs) * grow)
    return (hand, hips, feet)
}

/// The physics drawn over the cat: a rod from the hand to the hips and one from the hips to the feet, with
/// a weight on the end of each. The feet leave a fading trail of the last second, which shows them lag
/// behind the body and keep going after it stops. `fade` takes it all away again.
func drawRods(_ t: Double, age: Double, fade: Double = 1, ctx: CGContext) {
    guard age >= 0, fade > 0 else { return }
    let grow = easeOut(clamp01(age / 0.3))
    let (hand, hips, feet) = rodWeights(t, grow: grow)
    ctx.saveGState()
    ctx.setAlpha(fade)
    ctx.setLineCap(.round)
    let trail = min(1, age)
    let steps = Int(trail * dangleFPS)
    if steps > 1 {
        ctx.setLineWidth(3)
        for i in 1..<steps {
            let a = rodWeights(t - Double(i) / dangleFPS).feet
            let b = rodWeights(t - Double(i - 1) / dangleFPS).feet
            ctx.setStrokeColor(rodColour.copy(alpha: 0.7 * (1 - Double(i) / Double(steps)))!)
            ctx.move(to: a)
            ctx.addLine(to: b)
            ctx.strokePath()
        }
    }
    ctx.setLineWidth(2.5)
    ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.9))
    ctx.setLineDash(phase: 0, lengths: [5, 4])
    ctx.move(to: hand)
    ctx.addLine(to: hips)
    ctx.addLine(to: feet)
    ctx.strokePath()
    ctx.setLineDash(phase: 0, lengths: [])
    for (point, r) in [(hips, 6.0 * grow), (feet, 4.5 * grow)] {
        let dot = CGRect(x: point.x - r, y: point.y - r, width: r * 2, height: r * 2)
        ctx.setFillColor(rodColour)
        ctx.fillEllipse(in: dot)
        ctx.setStrokeColor(pixelPlum)
        ctx.setLineWidth(1.5)
        ctx.strokeEllipse(in: dot)
    }
    ctx.restoreGState()
}

/// The 35 dangling frames in a 7 by 5 grid, in video pixels, a column popping in each half-beat. The frame
/// the cat is in lights up.
func drawFrameGrid(state: DangleState, age: Double, ctx: CGContext) {
    guard age >= 0 else { return }
    let columns = 2 * DangleFrames.swings + 1
    let rows = 2 * DangleFrames.leans + 1
    let cell = 124.0
    let left = (Double(videoWidth) - cell * Double(columns)) / 2
    let top = 440.0
    let px = 3.0
    for row in 0..<rows {
        for column in 0..<columns {
            // The columns arrive from the middle out.
            let delay = Double(abs(column - DangleFrames.swings)) * 0.25 + Double(row) * 0.04
            let a = age - delay
            guard a >= 0 else { continue }
            let scale = a < 0.15 ? lerp(0.3, 1, easeOutBack(a / 0.15)) : 1
            let lit = state.lean == row - DangleFrames.leans && state.swing == column - DangleFrames.swings
            let x = left + Double(column) * cell
            let y = top + Double(row) * cell
            ctx.saveGState()
            ctx.translateBy(x: x + cell / 2, y: y + cell / 2)
            ctx.scaleBy(x: scale, y: scale)
            let box = CGRect(x: -cell / 2 + 4, y: -cell / 2 + 4, width: cell - 8, height: cell - 8)
            ctx.setFillColor(lit ? accent : pixelCream.copy(alpha: 0.82)!)
            ctx.addPath(pixelBoxPath(box, step: 4))
            ctx.fillPath()
            let size = 32 * px
            let frame = DangleFrames.index(lean: row - DangleFrames.leans, swing: column - DangleFrames.swings)
            let origin = CGPoint(x: -size / 2, y: -size / 2)
            drawImage(
                sprite("cat-\(dangleCoat.rawValue)-dangle-\(frame)"),
                in: CGRect(origin: origin, size: CGSize(width: size, height: size)),
                ctx: ctx)
            for eyeX in [9.0, 18.0] {
                let eye = sprite(dangleCoat.face("eyes-fed-up"))
                drawImage(
                    eye,
                    in: CGRect(
                        x: origin.x + eyeX * px, y: origin.y + 10 * px, width: Double(eye.width) * px,
                        height: Double(eye.height) * px), ctx: ctx)
            }
            ctx.restoreGState()
        }
    }
}

/// 8 to 13 s. Back to the dangle, with its physics drawn on, then its frames, the one in use lit.
func danglePhysics(_ t: Double) -> Shot {
    var shot = hangingShot(t)
    let since = t - DangleCue.physics
    shot.flash = 0.4 * exp(-since * 10)
    shot.camera.zoom += punch(t, DangleCue.physics, 0.12)
    shot.shake = shake(t, DangleCue.physics, 16)
    // Lower in the frame, under the grid of frames.
    let pull = easeInOut(clamp01((t - DangleCue.frames + 0.2) / 0.4))
    shot.camera.feet = lerp(1350, gridFeet, pull)
    shot.camera.zoom = lerp(shot.camera.zoom, gridZoom, pull)
    shot.camera.x = lerp(shot.camera.x, DangleHand.middle, pull)
    shot.camera.below = 120
    let state = dangleState(t)
    // The rods stay on over the grid, so you can see their angles pick the frame that lights up.
    shot.draw(.front) { ctx in drawRods(t, age: since - 0.25, ctx: ctx) }
    shot.draw(.screen) { ctx in drawFrameGrid(state: state, age: t - DangleCue.frames, ctx: ctx) }
    return shot
}

/// 13 to 14 s. Lights down, the rods fading, the cat lifted, hanging still.
func dangleLifting(_ t: Double) -> Shot {
    var shot = hangingShot(t)
    let fade = 1 - clamp01((t - DangleCue.lift) / 0.3)
    shot.draw(.front) { ctx in drawRods(t, age: t - DangleCue.physics - 0.25, fade: fade, ctx: ctx) }
    let u = clamp01((t - DangleCue.lift) / 0.3)
    shot.camera.feet = lerp(gridFeet, 1350, easeInOut(u))
    shot.camera.below = 120
    shot.night = 0.5 * u
    shot.camera.zoom = ramp(t, DangleCue.lift, DangleCue.drop, gridZoom, 2.3, easeIn)
    shot.shake = ramp(t, DangleCue.lift, DangleCue.drop, 0, 8, easeIn)
    return shot
}

/// 14 to 16 s. The payoff: big swings on the beat, then down onto the Dock.
func danglePayoff(_ t: Double) -> Shot {
    var shot = hangingShot(t)
    let since = t - DangleCue.drop
    shot.flash = 0.7 * exp(-since * 8)
    shot.night = 0.5 * (1 - clamp01(since / 0.15))
    shot.shake = shake(t, DangleCue.drop, 26)
    shot.camera.zoom += punch(t, DangleCue.drop, 0.2)
    for at in DangleCue.dropSwings { shot.camera.zoom += punch(t, at, 0.04) }
    return shot
}

/// 16 to 18.5 s. Put down, she sulks, and swats the cursor the moment it moves off beside her, as the app's
/// cat does. The cursor comes back from straight above, over her face, where she does not swat.
func dangleRevenge(_ t: Double) -> Shot {
    var shot = Shot(coat: dangleCoat)
    let hand = DangleHand.at(t)
    shot.catX = DangleHand.middle - 16.5 * spritePixel
    shot.pose = Pose(eyes: .named("fed-up"))
    if let frame = clipFrame(swatClip.0, swatClip.1, t - DangleCue.grudge + swatHitsAfter) {
        shot.pose = Pose(animation: "swat-right", frame: frame)
    }
    shot.cursor = hand
    clicks([DangleCue.putDown], at: DangleHand.at(DangleCue.putDown), t, into: &shot)
    shot.camera = swingCamera(following: CGPoint(x: DangleHand.middle, y: 0))
    shot.shake = shake(t, DangleCue.putDown, 6) + shake(t, DangleCue.grudge, 24)
    shot.camera.zoom += punch(t, DangleCue.grudge, 0.14)
    shot.flash = t >= DangleCue.grudge ? 0.35 * exp(-(t - DangleCue.grudge) * 12) : 0
    return shot
}

/// 18.5 to 20 s. Picked up again, lifted off the Dock, and the wind-up into frame 0.
func dangleAgain(_ t: Double) -> Shot {
    var shot = hangingShot(t)
    clicks([DangleCue.pickUpAgain], at: DangleHand.at(DangleCue.pickUpAgain), t, into: &shot)
    return shot
}

func dangleScene(_ t: Double) -> Shot {
    switch t {
    case ..<DangleCue.rewind: dangleHook(t)
    case ..<DangleCue.oldPickUp: dangleRewinding(t)
    case ..<DangleCue.physics: dangleFurniture(t)
    case ..<DangleCue.lift: danglePhysics(t)
    case ..<DangleCue.drop: dangleLifting(t)
    case ..<DangleCue.putDown: danglePayoff(t)
    case ..<DangleCue.pickUpAgain: dangleRevenge(t)
    default: dangleAgain(t)
    }
}

// Few words, each held 2 seconds or more.
let dangleCaptions: [(Double, String)] = [
    (0.0, "my Mac cat is\na *ragdoll* now"),
    (DangleCue.getIt, "get it?"),
    (DangleCue.rewind, "how it *started*"),
    (DangleCue.furniture, "*furniture*"),
    (DangleCue.physics, "so I added *physics*"),
    (DangleCue.frames, "*35* ways to dangle"),
    (DangleCue.drop, "she *hates* it"),
    (DangleCue.question, "pick her up\n*again*?"),
]

let danglePixelCaptions = PixelCaptions(
    dangleCaptions,
    hits: [
        (0, true), (DangleCue.rewind, true), (DangleCue.physics, true), (DangleCue.drop, true),
        (DangleCue.grudge, true),
    ]
        + (DangleCue.hookSwings + DangleCue.oldSwings + DangleCue.dropSwings).map { ($0, false) },
    impacts: [DangleCue.drop])

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// A wooden knock, for the rigid old cat stopping dead at each end of its swing.
    func clunk(_ at: Double) {
        track.add(at: at, length: 0.12, gain: 0.5) { u in
            (sin(2 * .pi * 210 * u) + 0.5 * sin(2 * .pi * 520 * u)) * exp(-u * 45)
        }
        tick(at, gain: 0.3)
    }

    /// The dangle video's sound effects.
    func dangle() {
        // The hook: a hit on frame 0, and a pop for "get it?".
        thud(0, gain: 0.6)
        pop(DangleCue.getIt, 0.7)
        // The rewind: a fast warble falling away.
        var phase = 0.0
        track.add(at: DangleCue.rewind, length: DangleCue.oldPickUp - DangleCue.rewind, gain: 0.12) { u in
            phase += (1600 - 2400 * u + 200 * sin(2 * .pi * 18 * u)) / sampleRate
            return square(phase) * min(1, u * 30)
        }
        // The old cat: picked up with a click, then a clunk at each end of its stiff swing.
        click(DangleCue.oldPickUp)
        for at in DangleCue.oldSwings { clunk(at) }
        // The physics: a hit and a sparkle.
        thud(DangleCue.physics, gain: 0.7)
        sparkle(DangleCue.physics + 0.25)
        // The frames fan out from the middle, a note a column, up the F major chord.
        for (i, note) in [72, 76, 79, 84].enumerated() { blip(DangleCue.frames + Double(i) * 0.25, note, gain: 0.12) }
        // The lift: a drumroll, hits closer and louder towards the drop.
        var at = DangleCue.lift
        while at < DangleCue.drop - 0.03 {
            let u = (at - DangleCue.lift) / (DangleCue.drop - DangleCue.lift)
            tick(at, gain: 0.12 + 0.3 * u)
            at += 0.12 - 0.08 * u
        }
        thud(DangleCue.drop)
        // The revenge: a soft landing, then the paw hits the cursor on the beat.
        thud(DangleCue.putDown, gain: 0.35)
        swipe(DangleCue.grudge)
        thud(DangleCue.grudge, gain: 0.7)
        pop(DangleCue.question, 1.1)
        click(DangleCue.pickUpAgain)
    }
}

#endif
