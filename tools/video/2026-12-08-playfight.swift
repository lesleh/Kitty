// The play fight video, made 2026-12-08: a photo of the user's real calico and ginger, asleep together, carries
// the hook "now I can watch my cats play fight while I'm working". Then the pixel calico and ginger play fight on
// the Dock as the app's two cats do: they slap paws in turns, he sits on her and washes, she shuffles aside, they
// square up, and on the drop he bolts and she chases him. They doze off apart, and it cuts back to the photo,
// which leads into frame 0.
//
// The photo is not in the repo: the video's script copies it into the stages folder. The cues are for the
// picture and the sound. The rest is built into one of them: the picture with -D PICTURE and the sound with
// -D SOUND. The thud comes from 2026-12-04-mouse.swift.

import Foundation

#if PICTURE
import CoreGraphics
#endif

/// A photo of the real calico and ginger asleep carries the hook, then the pixel pair play fight on the Dock:
/// slapping paws, a shuffle and a chase on the drop. It loops back to the photo.
struct PlayfightVideo: Video {
    let name = "playfight"
    #if PICTURE
    func scene(_ t: Double) -> Shot { playfightScene(t) }
    var captions: [(Double, String)] { playfightCaptions }
    var pixelCaptions: PixelCaptions? { playfightPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.playfight() }
    #endif
}

/// When things happen in the play fight video.
enum PlayfightCue {
    static let working = 2.0
    /// The cut from the photo to the pixel cats, mid-slap.
    static let cut = 4.0
    /// When each paw hits, and whose it is: hers first, then his, a beat apart, as the app's game plays.
    static let slaps: [(at: Double, calico: Bool)] = [
        (4.0, true), (4.5, false), (5.0, true), (5.5, false), (6.0, true), (6.5, false), (7.0, true), (7.5, false),
        (12.0, true), (12.5, false),
    ]
    /// The camera pulls back to the whole desktop, with the work window.
    static let pullBack = 6.0
    /// He walks over and sits on her, then washes. She shuffles aside, fed up.
    static let walkOver = 8.0
    static let sitsOnHer = 9.35
    static let wash = 9.5
    static let shuffle = 9.6
    static let squaredUp = 10.85
    /// The hush: both crouch and stare.
    static let stare = Music.breakdown
    /// He bolts, and she chases him.
    static let chase = Music.drop
    static let chaseEnds = 17.0
    static let caption = 17.0
    /// They yawn and doze off a beat apart, him first.
    static let gingerYawns = 17.25
    static let calicoYawns = 17.75
    static let yawnFor = 0.5
    /// The cut back to the photo, leading into frame 0.
    static let backToPhoto = 19.0
}

// MARK: - Picture

#if PICTURE

/// The photo of the real cats, from the video's script.
let playfightPhoto = loadImage(stages!.appendingPathComponent("playfight/photo.png"))

/// How the photo fills the frame. It is drawn a little low, with its plain wall stretched up above it, so the
/// captions sit on the wall and not on the cats' ears.
enum PlayfightPhoto {
    /// A point between the cats' faces, in the photo's pixels, and where it sits in the video.
    static let focus = CGPoint(x: 700, y: 760)
    static let focusOnScreen = CGPoint(x: 540, y: 890)
    /// Video pixels per photo pixel at zoom 1: the photo's height fills the frame.
    static let fit = 0.96
    /// Beside each cat's head, in the photo's pixels, where the sleep Zs rise from: low enough that they fade
    /// before they reach the caption.
    static let heads = [CGPoint(x: 560, y: 660), CGPoint(x: 1080, y: 540)]

    /// The zoom: a hit on frame 0, a slow push in, and the same framing again as it cuts back before the loop.
    static func zoom(_ t: Double) -> Double {
        if t >= PlayfightCue.backToPhoto { return ramp(t, PlayfightCue.backToPhoto, duration, 0.97, 1) }
        return ramp(t, 0, PlayfightCue.cut, 1, 1.12) + punch(t, 0, 0.1)
    }

    static func draw(_ t: Double, ctx: CGContext) {
        let scale = fit * zoom(t)
        let wobble = shake(t, 0, 18) + shake(t, PlayfightCue.backToPhoto, 12)
        let origin = CGPoint(
            x: focusOnScreen.x - focus.x * scale + wobble * sin(t * 83),
            y: focusOnScreen.y - focus.y * scale + wobble * cos(t * 71))
        let size = CGSize(width: Double(playfightPhoto.width) * scale, height: Double(playfightPhoto.height) * scale)
        ctx.saveGState()
        ctx.interpolationQuality = .high
        if origin.y > 0,
            let wall = playfightPhoto.cropping(to: CGRect(x: 0, y: 0, width: playfightPhoto.width, height: 24))
        {
            drawImage(wall, in: CGRect(x: origin.x, y: -4, width: size.width, height: origin.y + 6), ctx: ctx)
        }
        drawImage(playfightPhoto, in: CGRect(origin: origin, size: size), ctx: ctx)
        ctx.restoreGState()
        for (i, head) in heads.enumerated() {
            drawZs(
                from: CGPoint(x: origin.x + head.x * scale, y: origin.y + head.y * scale), t: t,
                offset: Double(i) * 0.5, ctx: ctx)
        }
    }

    /// The app's pixel sleep Zs, rising from a real cat's head, a new one every 2 beats. Each stream starts
    /// half a beat after the other, so the cats snore out of step.
    static func drawZs(from head: CGPoint, t: Double, offset: Double, ctx: CGContext) {
        let life = 2.5
        let first = Int((t - offset - life).rounded(.up))
        for n in first...Int((t - offset).rounded(.down)) {
            let age = t - offset - Double(n)
            guard age >= 0, age < life else { continue }
            let name = n % 2 == 0 ? "cat-effect-sleep-1" : "cat-effect-sleep-0"
            let fade = min(clamp01(age / 0.2), clamp01((life - age) / 0.6))
            let snap = { (v: Double) in (v / 9).rounded() * 9 }
            ctx.saveGState()
            ctx.setAlpha(fade)
            drawSprite(
                name, x: snap(head.x + 10 + age * 20 + 8 * sin(age * 3)), y: snap(head.y - 20 - age * 40),
                scale: 2.25, ctx: ctx)
            ctx.restoreGState()
        }
    }
}

/// Where each cat's window sits on the Dock, by its left edge: slapping paws, after he walks onto her, and after
/// she shuffles aside. The Dock in desktop.webp runs from 0 to 305 points.
enum PlayfightSpots {
    static let calicoSlaps = 60.0
    static let gingerSlaps = 164.0
    static let gingerOnHer = 110.0
    static let calicoAside = 10.0
    /// The furthest right a window can sit with the whole cat over the Dock.
    static let dockEnd = 177.0
    static let walkSpeed = 40.0
}

/// The chase, as the app's Chase action plays it, a tick at a time: he runs to each end of the Dock in turn,
/// and she keeps 110 points behind him, a little quicker, on whichever side of him she is.
enum PlayfightChase {
    static let fleeSpeed = 140.0
    static let chaseSpeed = 160.0
    static let gap = 110.0
    static let tick = 1 / fps

    struct Tick {
        let calico: Double
        let ginger: Double
        /// Which way each is running: -1 left, 1 right, 0 still.
        let calicoRuns: Int
        let gingerRuns: Int
    }

    static let ticks: [Tick] = {
        var calico = PlayfightSpots.calicoAside
        var ginger = PlayfightSpots.gingerOnHer
        var spots = [PlayfightSpots.dockEnd, 0, PlayfightSpots.dockEnd]
        var result: [Tick] = []
        for _ in 0..<Int(((PlayfightCue.chaseEnds - PlayfightCue.chase) * fps).rounded()) {
            var gingerRuns = 0
            if let spot = spots.first {
                let remaining = spot - ginger
                let step = min(abs(remaining), fleeSpeed * tick)
                ginger += remaining < 0 ? -step : step
                gingerRuns = remaining < 0 ? -1 : 1
                if abs(remaining) <= step { spots.removeFirst() }
            }
            let target = min(max(ginger < calico ? ginger + gap : ginger - gap, 0), PlayfightSpots.dockEnd)
            let remaining = target - calico
            let step = min(abs(remaining), chaseSpeed * tick)
            calico += remaining < 0 ? -step : step
            let calicoRuns = abs(remaining) > 0.5 ? (remaining < 0 ? -1 : 1) : 0
            result.append(Tick(calico: calico, ginger: ginger, calicoRuns: calicoRuns, gingerRuns: gingerRuns))
        }
        return result
    }()

    static func at(_ t: Double) -> Tick {
        ticks[min(ticks.count - 1, max(0, Int((t - PlayfightCue.chase) * fps)))]
    }
}

/// Each cat's window, by its left edge.
func playfightCalicoX(_ t: Double) -> Double {
    if t >= PlayfightCue.chase { return PlayfightChase.at(t).calico }
    let walked = (t - PlayfightCue.shuffle) * PlayfightSpots.walkSpeed
    return PlayfightSpots.calicoSlaps
        - min(max(0, walked), PlayfightSpots.calicoSlaps - PlayfightSpots.calicoAside)
}

func playfightGingerX(_ t: Double) -> Double {
    if t >= PlayfightCue.chase { return PlayfightChase.at(t).ginger }
    let walked = (t - PlayfightCue.walkOver) * PlayfightSpots.walkSpeed
    return PlayfightSpots.gingerSlaps
        - min(max(0, walked), PlayfightSpots.gingerSlaps - PlayfightSpots.gingerOnHer)
}

/// The app's swat, with the paw hitting at `hit`, towards the other cat. The cat leans back a pixel for the
/// wind-up and lunges 2 for the strike, as the app's lunge does.
func playfightSwat(_ t: Double, calico: Bool) -> Pose? {
    let lunge = [-1, -1, 2, 2, 0]
    for slap in PlayfightCue.slaps where slap.calico == calico {
        if let frame = clipFrame(swatClip.0, swatClip.1, t - slap.at + swatHitsAfter) {
            return Pose(
                animation: calico ? "swat-right" : "swat-left", frame: frame,
                offsetX: lunge[frame] * (calico ? 1 : -1))
        }
    }
    return nil
}

/// A cat running in the chase, on the app's run: the walk frames, twice as fast.
func playfightRunning(_ t: Double, runs: Int, facing: Int) -> Pose {
    if runs == 0 { return Pose(eyes: .gaze(facing, 0)) }
    return Pose(animation: "walk", frame: Int(t / 0.07) % 4, flipped: runs < 0)
}

/// The crouch in the hush, shifting side to side as the app's pounce wiggle does.
func playfightCrouch(_ t: Double) -> Pose {
    Pose(animation: "crouch", frame: Int((t - PlayfightCue.stare) / 0.12) % 2)
}

/// A yawn, then asleep, breathing, with the Zs.
func playfightDozing(_ t: Double, yawns: Double, facing: Int) -> Pose {
    if t < yawns { return Pose(eyes: .gaze(facing, 0)) }
    if t < yawns + PlayfightCue.yawnFor { return Pose(eyes: .named("closed"), mouth: "yawn") }
    let breath = Int((t - yawns - PlayfightCue.yawnFor) / 1.4) % 2
    return Pose(animation: "sleep", frame: breath, effects: ["sleep"], effectsRise: breath)
}

func playfightCalicoPose(_ t: Double) -> Pose {
    if let swat = playfightSwat(t, calico: true) { return swat }
    switch t {
    case ..<PlayfightCue.sitsOnHer: return Pose(eyes: .gaze(1, 0))
    case ..<PlayfightCue.shuffle: return Pose(eyes: .named("fed-up"))
    case ..<PlayfightCue.squaredUp:
        return Pose(animation: "walk", frame: Int((t - PlayfightCue.shuffle) / 0.15) % 4, flipped: true)
    case ..<11.5: return Pose(eyes: .named("fed-up"))
    case ..<PlayfightCue.stare: return Pose(eyes: .gaze(1, 0))
    case ..<PlayfightCue.chase: return playfightCrouch(t)
    case ..<PlayfightCue.chaseEnds:
        let tick = PlayfightChase.at(t)
        return playfightRunning(t, runs: tick.calicoRuns, facing: tick.ginger > tick.calico ? 1 : -1)
    default: return playfightDozing(t, yawns: PlayfightCue.calicoYawns, facing: 1)
    }
}

func playfightGingerPose(_ t: Double) -> Pose {
    if let swat = playfightSwat(t, calico: false) { return swat }
    let wash = [0, 1, 0, 1, 0, 1, 2, 3, 2, 3, 2]
    switch t {
    case ..<PlayfightCue.walkOver: return Pose(eyes: .gaze(-1, 0))
    case ..<PlayfightCue.sitsOnHer:
        return Pose(animation: "walk", frame: Int((t - PlayfightCue.walkOver) / 0.15) % 4, flipped: true)
    case ..<PlayfightCue.wash: return Pose(eyes: .named("happy"))
    case ..<PlayfightCue.stare:
        if let frame = clipFrame(wash, every: 0.22, t - PlayfightCue.wash) {
            return Pose(animation: "groom", frame: frame)
        }
        return Pose(eyes: .gaze(-1, 0))
    case ..<PlayfightCue.chase: return playfightCrouch(t)
    case ..<PlayfightCue.chaseEnds:
        return playfightRunning(t, runs: PlayfightChase.at(t).gingerRuns, facing: -1)
    default: return playfightDozing(t, yawns: PlayfightCue.gingerYawns, facing: -1)
    }
}

/// Puffs of dust behind each running cat, every 0.21 seconds of the chase.
func playfightDust(_ t: Double) -> [Dust] {
    guard t >= PlayfightCue.chase, t < PlayfightCue.chaseEnds + 0.5 else { return [] }
    var bursts: [Dust] = []
    let starts = stride(from: PlayfightCue.chase, through: min(t, PlayfightCue.chaseEnds), by: 0.21)
    for (n, start) in starts.enumerated() {
        let tick = PlayfightChase.at(start)
        for (x, runs, seed) in [(tick.calico, tick.calicoRuns, 1), (tick.ginger, tick.gingerRuns, 2)] where runs != 0 {
            bursts.append(
                Dust(at: CGPoint(x: x + 64 - Double(runs) * 36, y: ground), age: t - start, seed: n * 3 + seed))
        }
    }
    return bursts
}

/// The work: an editor window over the desktop, with code typing itself in from the cut onwards.
enum PlayfightWork {
    /// High enough to stay out of the close shots of the cats, which show the desktop from about 400 points down.
    static let frame = CGRect(x: 22, y: 90, width: 430, height: 300)
    /// Each line of code: its indent, then runs of characters in a colour.
    static let lines: [(indent: Int, runs: [(Int, Int)])] = [
        (0, [(6, 0), (11, 1), (2, 3)]), (1, [(3, 0), (5, 3), (2, 3), (9, 2)]), (1, [(3, 0), (7, 3), (2, 3), (4, 2)]),
        (0, []), (1, [(4, 0), (6, 1), (14, 3)]), (2, [(5, 0), (4, 3), (3, 3), (12, 1)]),
        (2, [(2, 0), (8, 3), (3, 3), (5, 2), (2, 3)]), (3, [(6, 0), (13, 3)]), (2, [(1, 3)]),
        (2, [(3, 0), (6, 3), (3, 3), (10, 1), (4, 2)]), (1, [(1, 3)]), (0, []), (1, [(4, 0), (9, 1), (8, 3)]),
        (2, [(6, 0), (11, 3), (6, 2)]), (1, [(1, 3)]), (0, [(1, 3)]),
    ]
    static let colours = [
        CGColor(srgbRed: 0.99, green: 0.37, blue: 0.53, alpha: 1),
        CGColor(srgbRed: 0.40, green: 0.82, blue: 0.94, alpha: 1),
        CGColor(srgbRed: 0.99, green: 0.56, blue: 0.29, alpha: 1),
        CGColor(srgbRed: 0.86, green: 0.87, blue: 0.9, alpha: 1),
    ]
    static let charWidth = 6.4
    static let lineHeight = 15.0
    /// Characters typed a second.
    static let speed = 24.0

    static func draw(_ t: Double, ctx: CGContext) {
        let window = CGPath(roundedRect: frame, cornerWidth: 10, cornerHeight: 10, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 10), blur: 30, color: CGColor(gray: 0, alpha: 0.45))
        ctx.setFillColor(CGColor(srgbRed: 0.12, green: 0.12, blue: 0.15, alpha: 0.97))
        ctx.addPath(window)
        ctx.fillPath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(window)
        ctx.clip()
        ctx.setFillColor(CGColor(srgbRed: 0.19, green: 0.19, blue: 0.23, alpha: 1))
        ctx.fill(CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: 26))
        ctx.restoreGState()
        for (i, colour) in [(0.99, 0.37, 0.34), (0.99, 0.74, 0.18), (0.16, 0.79, 0.25)].enumerated() {
            ctx.setFillColor(CGColor(srgbRed: colour.0, green: colour.1, blue: colour.2, alpha: 1))
            ctx.fillEllipse(in: CGRect(x: frame.minX + 12 + Double(i) * 18, y: frame.minY + 8, width: 11, height: 11))
        }
        var typed = Int(max(0, t - PlayfightCue.cut) * speed)
        var caret = CGPoint(x: frame.minX + 20, y: frame.minY + 44)
        for (row, line) in lines.enumerated() {
            let y = frame.minY + 44 + Double(row) * lineHeight
            var x = frame.minX + 20 + Double(line.indent) * 4 * charWidth
            caret = CGPoint(x: x, y: y)
            for (count, colour) in line.runs {
                let shown = min(count, typed)
                typed -= shown
                guard shown > 0 else { break }
                ctx.setFillColor(colours[colour])
                ctx.fill(CGRect(x: x, y: y, width: Double(shown) * charWidth - 2, height: 8))
                x += Double(shown + 1) * charWidth
                caret = CGPoint(x: x - charWidth + 2, y: y)
            }
            guard typed > 0 else { break }
            typed -= 1
        }
        // The caret blinks on the beat.
        if Int(t * 2) % 2 == 0 {
            ctx.setFillColor(CGColor(gray: 0.95, alpha: 1))
            ctx.fill(CGRect(x: caret.x, y: caret.y - 3, width: 2, height: 14))
        }
    }
}

/// The camera on the cats: close on both, pulled back to the whole desktop while she types, close again, wider
/// for the chase, and close on them dozing.
func playfightCamera(_ t: Double, calico: Double, ginger: Double) -> Camera {
    let between = (calico + ginger) / 2 + 64
    var camera = Camera(x: between, zoom: 1.8, feet: 1350, below: 30)
    switch t {
    case PlayfightCue.pullBack..<PlayfightCue.walkOver:
        let out = easeInOut(clamp01((t - PlayfightCue.pullBack) / 1.0))
        camera.zoom = lerp(1.8, 1.0, out)
        camera.x = lerp(between, 236.8, out)
    case PlayfightCue.walkOver..<PlayfightCue.stare:
        let back = easeInOut(clamp01((t - PlayfightCue.walkOver) / 0.6))
        camera.zoom = lerp(1.0, 1.8, back)
    case PlayfightCue.stare..<PlayfightCue.chase:
        camera.zoom = ramp(t, PlayfightCue.stare, PlayfightCue.chase, 1.8, 2.05, easeIn)
    case PlayfightCue.chase..<PlayfightCue.chaseEnds:
        camera.zoom = 1.5
        camera.x = 152.5
    case PlayfightCue.chaseEnds...:
        camera.zoom = ramp(t, PlayfightCue.chaseEnds, PlayfightCue.chaseEnds + 0.8, 1.5, 1.8)
        camera.x = lerp(152.5, between, easeInOut(clamp01((t - PlayfightCue.chaseEnds) / 0.8)))
    default: break
    }
    return camera
}

/// 4 to 19 s. The pixel cats on the Dock, with the work window behind them.
func playfightOnTheDock(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catHidden = true
    let calico = playfightCalicoX(t)
    let ginger = playfightGingerX(t)
    shot.draw(.desktop) { ctx in PlayfightWork.draw(t, ctx: ctx) }
    for dust in playfightDust(t) { shot.add(dust) }
    // He is drawn in front, so he sits on her rather than behind her.
    shot.add(RowCat(coat: .calico, x: calico, pose: playfightCalicoPose(t)))
    shot.add(RowCat(coat: .ginger, x: ginger, pose: playfightGingerPose(t)))
    shot.camera = playfightCamera(t, calico: calico, ginger: ginger)
    for slap in PlayfightCue.slaps {
        shot.camera.zoom += punch(t, slap.at, 0.04)
        shot.shake += shake(t, slap.at, 8)
    }
    shot.camera.zoom += punch(t, PlayfightCue.cut, 0.12) + punch(t, PlayfightCue.chase, 0.2)
    shot.shake += shake(t, PlayfightCue.cut, 18) + shake(t, PlayfightCue.chase, 30)
    if t >= PlayfightCue.stare && t < PlayfightCue.chase {
        shot.night = 0.45 * clamp01((t - PlayfightCue.stare) / 0.2)
    }
    shot.flash = 0.5 * exp(-max(0, t - PlayfightCue.cut) * 10) * (t >= PlayfightCue.cut ? 1 : 0)
    if t >= PlayfightCue.chase { shot.flash = max(shot.flash, 0.7 * exp(-(t - PlayfightCue.chase) * 8)) }
    return shot
}

/// 0 to 4 s, and 19 to 20 s. The real cats, asleep.
func playfightPhotoShot(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catHidden = true
    shot.draw(.screen) { ctx in PlayfightPhoto.draw(t, ctx: ctx) }
    if t >= PlayfightCue.backToPhoto { shot.flash = 0.4 * exp(-(t - PlayfightCue.backToPhoto) * 10) }
    return shot
}

func playfightScene(_ t: Double) -> Shot {
    t < PlayfightCue.cut || t >= PlayfightCue.backToPhoto ? playfightPhotoShot(t) : playfightOnTheDock(t)
}

// Each caption held 2 seconds or more. The empty one clears the screen for the pixel cats.
let playfightCaptions: [(Double, String)] = [
    (0.0, "now I can watch\nmy cats *play fight*"),
    (PlayfightCue.working, "while I'm\n*working*"),
    (PlayfightCue.cut, ""),
    (PlayfightCue.caption, "the real ones still\nhaven't *moved*"),
]

let playfightPixelCaptions = PixelCaptions(
    playfightCaptions,
    hits: [(0, true), (PlayfightCue.cut, true), (PlayfightCue.chase, true), (PlayfightCue.backToPhoto, true)]
        + PlayfightCue.slaps.map { ($0.at, false) }, style: .box)

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// The play fight video's sound effects.
    func playfight() {
        // The real cats: a hit on frame 0, a purr, and the captions popping in.
        thud(0, gain: 0.6)
        pop(0, 1.1)
        purr(0.5)
        pop(PlayfightCue.working, 1.2)
        purr(2.5)
        // The cut to the pixel cats, and every slap.
        whoosh(PlayfightCue.cut - 0.3, length: 0.3, gain: 0.3)
        for slap in PlayfightCue.slaps {
            swipe(slap.at, gain: 0.8)
            tick(slap.at, gain: slap.calico ? 0.3 : 0.24)
        }
        thud(PlayfightCue.cut, gain: 0.5)
        // The pull back, and the typing.
        whoosh(PlayfightCue.pullBack, length: 1.0, gain: 0.2)
        for i in 0..<Int(4.0 / 0.125) where i % 7 != 6 {
            tick(PlayfightCue.cut + 1 + Double(i) * 0.125, gain: 0.07)
        }
        // He walks over and sits on her. She sighs and shuffles off.
        for i in 0..<9 { tick(PlayfightCue.walkOver + Double(i) * 0.15, gain: 0.06) }
        pop(PlayfightCue.sitsOnHer, 0.8)
        sigh(PlayfightCue.shuffle - 0.1)
        for i in 0..<8 { tick(PlayfightCue.shuffle + Double(i) * 0.15, gain: 0.06) }
        // The hush: both crouch and wiggle.
        for i in 0..<8 { tick(PlayfightCue.stare + Double(i) * 0.12, gain: 0.12) }
        // The drop: he bolts and she chases, skidding at each turn.
        thud(PlayfightCue.chase, gain: 0.9)
        zoomies(PlayfightCue.chase)
        zoomies(PlayfightCue.chase + 1.5)
        // The ending line, the yawns, and back to the real cats.
        pop(PlayfightCue.caption, 1.1)
        sigh(PlayfightCue.gingerYawns)
        sigh(PlayfightCue.calicoYawns)
        whoosh(PlayfightCue.backToPhoto - 0.3, length: 0.3, gain: 0.25)
        purr(PlayfightCue.backToPhoto)
    }
}

#endif
