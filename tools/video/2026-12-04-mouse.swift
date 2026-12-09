// The mouse video, made 2026-12-04. The cat spots a mouse out of its hole and chases it up and down the Dock,
// to music that keeps speeding up. The mouse dives into its hole on the drop, the music stops dead, and the cat
// sulks, then grooms while the mouse sneaks back out, which is the loop's first frame.
//
// The cues are for the picture and the sound. The rest is built into one of them: the picture with
// -D PICTURE and the sound with -D SOUND. 2026-12-04-mouse.sh builds them.

import Foundation
#if PICTURE
import CoreGraphics
#endif

/// The cat spots a mouse, chases it up and down the Dock to music that keeps speeding up, and misses as it
/// dives into its hole on the drop.
struct MouseVideo: Video {
    let name = "mouse"
    #if PICTURE
    func scene(_ t: Double) -> Shot { mouseScene(t) }
    var captions: [(Double, String)] { mouseCaptions }
    var pixelCaptions: PixelCaptions? { mousePixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.mouse() }
    func musicParts(_ parts: Set<Part>) -> Track { mouseSoundtrack(parts) }
    var barLines: [Double] { MouseCue.barLines }
    #endif
}

/// When things happen in the mouse video. The chase is 32 beats whose tempo rises steadily from 120 to
/// 200 beats a minute, so its cues sit on those beats rather than on the theme's half-second grid.
enum MouseCue {
    static let chaseStart = 2.0
    /// The mouse is all the way into its hole, and the chase music stops dead.
    static let miss = Music.drop
    /// The theme comes back on its turnaround, which leads into the loop.
    static let resume = 16.0

    /// The time of the chase's beat `n`, from 0 to 32. The tempo rises by 80 beats a minute over 12 seconds,
    /// so beat `n` comes `u` seconds into the chase where 2u + u² / 18 = n.
    static func beat(_ n: Double) -> Double { chaseStart - 18 + (324 + 18 * n).squareRoot() }

    static let stopsGrooming = 0.5
    /// The cat spots the mouse and crouches.
    static let spots = 1.0
    static let mouseFreezes = 1.5
    static let firstLeap = 1.6
    static let bolt = 1.75
    /// The cat lands between the mouse and its hole: at the start of the chase, then twice more.
    static let landings = [beat(0), beat(8), beat(14)]
    /// The cat leaps from the corner back over the mouse, landing in front of the hole again.
    static let leaps = [beat(7), beat(13)]
    /// Every swat at the cornered mouse. All of them miss.
    static let swats = [beat(4), beat(6), beat(12), beat(16), beat(18), beat(20), beat(22)]
    /// The swats the mouse dodges by running under the cat, not by ducking.
    static let dodges = [beat(6), beat(12)]
    /// The mouse runs up and over the cat, and comes down on the side nearest the hole.
    static let climb = beat(24)
    /// It comes down off the cat as the slow motion starts.
    static var offCat: Double { slowMotion }
    static let almost = beat(26)
    /// The last bar plays in slow motion, as the cat makes its last leap.
    static let slowMotion = beat(28)
    static let holeCloses = 14.3
    static let hiss = 15.0
    static let walkHome = 16.5
    static let groom = 18.0
    static let holeOpens = 18.5
    static let eyes = 19.0
    static let emerge = 19.4
    /// Where the music changes, for cutting it into clips in the Audacity project: each bar of the chase.
    static let barLines = [0.0] + (0...8).map { beat(Double($0) * 4) } + [16.0, 18.0]
}

// MARK: - Picture

#if PICTURE

/// Places on the Dock, in screen points: the left edges of the cat's and the mouse's frames. The cat is
/// 128 points wide and the mouse 80, and the Dock runs from 0 to about 300.
enum MouseSpot {
    /// The hole's left edge, near the right end of the Dock. Its middle is the way in.
    static let hole = 248.0
    static let holeMiddle = hole + 24
    /// Where the cat grooms at the start and end.
    static let catHome = 20.0
    /// Where the mouse comes out of the hole to, and where it sniffs its way to.
    static let mouseOut = 175.0
    static let mouseSniff = 160.0
    /// Where the cat lands to block the hole, and where it stands over the cornered mouse.
    static let block = 120.0
    static let corner = 72.0
    /// Where the mouse stops by the cat's back paws, and its corner at the edge of the screen.
    static let skid = 45.0
    static let edge = 0.0
    /// Where the mouse comes down after running over the cat, and where the cat's last leap lands.
    static let offCat = 205.0
    static let lastLanding = 125.0
}

/// Points a second: the cat's run, as in the app's CatTuning, and the mouse's dash.
let catRun = 220.0
let mouseDash = 220.0

/// The mouse's last dash, in the scene's own time: from coming down off the cat to all the way into the hole.
let dashEnd = MouseCue.offCat + (MouseSpot.holeMiddle - MouseSpot.offCat) / mouseDash
/// How fast the scene runs in the slow motion, so the dash ends on the miss.
let slowRate = (dashEnd - MouseCue.slowMotion) / (MouseCue.miss - MouseCue.slowMotion)

/// The scene's own time at video time `t`: held back through the slow motion.
func sceneClock(_ t: Double) -> Double {
    if t <= MouseCue.slowMotion { return t }
    if t < MouseCue.miss { return MouseCue.slowMotion + (t - MouseCue.slowMotion) * slowRate }
    return dashEnd + t - MouseCue.miss
}

/// The video time at the scene's time `clock`, the other way round from `sceneClock`.
func videoTime(sceneClock clock: Double) -> Double {
    clock <= MouseCue.slowMotion ? clock : MouseCue.slowMotion + (clock - MouseCue.slowMotion) / slowRate
}

/// A run along the Dock at a steady speed from `start`: where it has got to, and whether it is still going.
func run(_ t: Double, from: Double, to: Double, start: Double, speed: Double) -> (x: Double, moving: Bool) {
    let travelled = max(0, t - start) * speed
    guard travelled < abs(to - from) else { return (to, false) }
    return (from + (to > from ? travelled : -travelled), t >= start)
}

/// A leap's height in sprite pixels, `u` of the way through it.
func arc(_ u: Double, height: Double) -> Double { (sin(.pi * clamp01(u)) * height).rounded() }

// MARK: The cat

func mouseCat(_ t: Double) -> (x: Double, pose: Pose) {
    let cue = MouseCue.self
    let spot = MouseSpot.self
    let groom = Pose(animation: "groom", frame: Int(t * 4) % 4)
    let wiggle = Pose(animation: "crouch", frame: Int(t / 0.12) % 2)
    let watching = Pose(eyes: .named("hunting"))

    // The opening: grooming, then the mouse catches its eye.
    if t < cue.stopsGrooming { return (spot.catHome, groom) }
    if t < cue.spots { return (spot.catHome, Pose(eyes: t < 0.75 ? .named("closed") : .gaze(1, 0))) }
    if t < cue.firstLeap { return (spot.catHome, wiggle) }
    if t < cue.chaseStart {
        let u = (t - cue.firstLeap) / (cue.chaseStart - cue.firstLeap)
        return (lerp(spot.catHome, spot.block, u), Pose(animation: "leap", lift: arc(u, height: 16)))
    }

    // The chase: each landing in front of the hole, the cat turns and runs at the mouse in the corner, swats,
    // and leaps back over it.
    if t < cue.climb {
        for swat in cue.swats {
            if let frame = clipFrame(swatClip.0, swatClip.1, t - swat + swatHitsAfter) {
                return (spot.corner, Pose(animation: "swat-left", frame: frame))
            }
        }
        for leap in cue.leaps where t < leap + 0.6 {
            let land = cue.landings[cue.leaps.firstIndex(of: leap)! + 1]
            if t >= leap - 0.3 && t < leap { return (spot.corner, wiggle) }
            if t >= leap && t < land {
                let u = (t - leap) / (land - leap)
                return (lerp(spot.corner, spot.block, u), Pose(animation: "leap", lift: arc(u, height: 14)))
            }
        }
        let landing = cue.landings.last { $0 <= t }!
        if t < landing + 0.2 { return (spot.block, Pose(animation: "crouch")) }
        let dash = run(t, from: spot.block, to: spot.corner, start: landing + 0.2, speed: catRun)
        if dash.moving { return (dash.x, Pose(animation: "walk", frame: Int(t / 0.06) % 4, flipped: true)) }
        return (spot.corner, watching)
    }

    // The mouse runs over its head, and its eyes follow it up and over.
    let clock = sceneClock(t)
    if clock < cue.offCat {
        let mouse = mouseClimb(clock)
        let dx = mouse.x + 40 - (spot.corner + 64)
        return (spot.corner, Pose(eyes: .gaze(dx > 30 ? 1 : dx < -30 ? -1 : 0, mouse.lift > 60 ? -1 : 0)))
    }
    // The last leap, after the mouse, in slow motion.
    let takeOff = cue.offCat + 0.1
    if clock < takeOff { return (spot.corner, Pose(animation: "crouch")) }
    if t < cue.miss {
        let u = (clock - takeOff) / (dashEnd - takeOff)
        return (lerp(spot.corner, spot.lastLanding, u), Pose(animation: "leap", lift: arc(u, height: 14)))
    }

    // The sulk: flat on the spot, a hiss, then a sigh and the walk home to groom as if nothing happened.
    if t < cue.miss + 0.5 { return (spot.lastLanding, Pose(animation: "crouch")) }
    if t >= cue.hiss && t < cue.hiss + 0.6 {
        return (spot.lastLanding, Pose(eyes: .named("hunting"), mouth: "open"))
    }
    if t < cue.resume { return (spot.lastLanding, Pose(animation: "crouch", frame: Int(t / 0.3) % 2)) }
    if t < cue.walkHome { return (spot.lastLanding, Pose(eyes: .named("closed"))) }
    if t < cue.groom {
        let u = (t - cue.walkHome) / (cue.groom - cue.walkHome)
        let x = lerp(spot.lastLanding, spot.catHome, u)
        return (x, Pose(animation: "walk", frame: Int(t / 0.15) % 4, flipped: true))
    }
    return (spot.catHome, groom)
}

// MARK: The mouse

/// One drawing of the mouse: `x` is the left edge of its frame, and `lift` is in points above the Dock.
struct MouseDrawing {
    var x: Double
    var sprite: String
    var flipped = false
    var lift = 0.0
    /// The mouse is hidden right of this, inside its hole.
    var hiddenFrom: Double? = nil
}

func running(_ t: Double, x: Double, flipped: Bool, lift: Double = 0, every: Double = 0.05) -> MouseDrawing {
    MouseDrawing(x: x, sprite: "mouse-run-\(Int(t / every) % 2)", flipped: flipped, lift: lift)
}

/// The mouse sitting up, centred where its running frame would be, trembling when it is cornered.
func frozen(_ t: Double, x: Double, flipped: Bool, tremble: Bool = false) -> MouseDrawing {
    let shiver = tremble ? Double(Int(t * 15) % 2) * spritePixel : 0
    return MouseDrawing(x: x + 4 * spritePixel + shiver, sprite: "mouse-alert-0", flipped: flipped)
}

/// The mouse on its way up and over the cat, in the scene's time.
func mouseClimb(_ clock: Double) -> MouseDrawing {
    let u = clamp01((clock - MouseCue.climb) / (MouseCue.offCat - MouseCue.climb))
    return running(
        clock, x: lerp(MouseSpot.edge, MouseSpot.offCat, u), flipped: false, lift: sin(.pi * u) * 130, every: 0.07)
}

func mouseFigure(_ t: Double) -> MouseDrawing? {
    let cue = MouseCue.self
    let spot = MouseSpot.self
    // It ducks a little hop under every swat it doesn't run from.
    func cornered(_ t: Double) -> MouseDrawing {
        var drawing = frozen(t, x: spot.edge, flipped: false, tremble: true)
        for swat in cue.swats where !cue.dodges.contains(swat) && t >= swat - 0.08 && t < swat + 0.2 {
            drawing.lift = arc((t - swat + 0.08) / 0.28, height: 6) * spritePixel
        }
        return drawing
    }

    // Out of its hole and sniffing about, then frozen, then off under the leaping cat.
    if t < cue.mouseFreezes {
        let x = ramp(t, 0, cue.mouseFreezes, spot.mouseOut, spot.mouseSniff)
        return running(t, x: x, flipped: true, every: 0.2)
    }
    if t < cue.bolt { return frozen(t, x: spot.mouseSniff, flipped: true) }
    let bolt = run(t, from: spot.mouseSniff, to: spot.edge, start: cue.bolt, speed: mouseDash)
    if bolt.moving { return running(t, x: bolt.x, flipped: true) }

    if t < cue.climb {
        // Each dodge: a dash right under the cat, a stop at its back paws as it lands, then back to the corner.
        for (dodge, landing) in zip(cue.dodges, cue.landings.dropFirst()) where t >= dodge && t < landing + 0.45 {
            if t < landing {
                let u = (t - dodge) / (landing - dodge)
                let hop = dodge == cue.dodges[1] ? arc(u * 3, height: 6) * spritePixel : 0
                return running(t, x: lerp(spot.edge, spot.skid, easeOut(u)), flipped: false, lift: hop)
            }
            if t < landing + 0.12 { return frozen(t, x: spot.skid, flipped: false) }
            let back = run(t, from: spot.skid, to: spot.edge, start: landing + 0.12, speed: mouseDash * 0.75)
            if back.moving { return running(t, x: back.x, flipped: true) }
        }
        return cornered(t)
    }

    let clock = sceneClock(t)
    if clock < cue.offCat { return mouseClimb(clock) }
    if clock < dashEnd {
        let x = spot.offCat + (clock - cue.offCat) * mouseDash
        var drawing = running(clock, x: x, flipped: false)
        drawing.hiddenFrom = spot.holeMiddle
        return drawing
    }
    // Back out of the hole behind the cat's back, slowing to a sniff as the loop starts again.
    if t >= cue.emerge {
        let x = ramp(t, cue.emerge, duration, spot.holeMiddle, spot.mouseOut, easeOut)
        var drawing = running(t, x: x, flipped: true, every: 0.2)
        drawing.hiddenFrom = spot.holeMiddle
        return drawing
    }
    return nil
}

/// Which of the hole's opening frames shows, or nil while it is closed.
func holeFrame(_ t: Double) -> Int? {
    let cue = MouseCue.self
    if t >= cue.holeCloses && t < cue.holeCloses + 0.2 { return 3 - min(3, Int((t - cue.holeCloses) / 0.05)) }
    if t >= cue.holeCloses + 0.2 && t < cue.holeOpens { return nil }
    if t >= cue.holeOpens && t < cue.holeOpens + 0.2 { return min(3, Int((t - cue.holeOpens) / 0.05)) }
    return 3
}

func drawMouse(_ mouse: MouseDrawing, ctx: CGContext) {
    let image = sprite(mouse.sprite)
    let top = ground - Double(image.height) * spritePixel - mouse.lift
    ctx.saveGState()
    if let edge = mouse.hiddenFrom { ctx.clip(to: CGRect(x: -1000, y: -1000, width: edge + 1000, height: 3000)) }
    if mouse.lift == 0 {
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
        ctx.fill(CGRect(x: mouse.x + 14, y: ground - spritePixel, width: 52, height: spritePixel))
    }
    drawSprite(mouse.sprite, x: mouse.x, y: top, flipped: mouse.flipped, ctx: ctx)
    ctx.restoreGState()
}

func drawHole(_ t: Double, ctx: CGContext) {
    guard let frame = holeFrame(t) else { return }
    drawSprite("mouse-hole-\(frame)", x: MouseSpot.hole, y: ground - 11 * spritePixel, ctx: ctx)
    // Eyes glinting in the dark before the mouse comes out, with a blink.
    let blink = t >= MouseCue.eyes + 0.2 && t < MouseCue.eyes + 0.25
    if t >= MouseCue.eyes && t < MouseCue.emerge && !blink {
        drawSprite("mouse-eyes-0", x: MouseSpot.hole + 18, y: ground - 5 * spritePixel, ctx: ctx)
    }
}

// MARK: The camera and the scene

/// The camera: the whole Dock, which is the whole chase, with a push in when the cat spots the mouse and
/// a slow push in towards the hole for the last leap and the sulk.
func mouseCamera(_ t: Double) -> Camera {
    let arena = Camera(x: 158, zoom: 1.6, feet: 1350, below: 70)
    let spotted = Camera(x: 150, zoom: 2.0, feet: 1380, below: 70)
    let close = Camera(x: 205, zoom: 2.25, feet: 1400, below: 70)
    func blend(_ a: Camera, _ b: Camera, _ progress: Double) -> Camera {
        let u = clamp01(progress)
        return Camera(
            x: lerp(a.x, b.x, u), zoom: lerp(a.zoom, b.zoom, u), feet: lerp(a.feet, b.feet, u),
            below: lerp(a.below, b.below, u))
    }
    let cue = MouseCue.self
    switch t {
    case ..<cue.spots: return arena
    case ..<cue.firstLeap: return blend(arena, spotted, easeOut((t - cue.spots) / 0.3))
    case ..<cue.chaseStart: return blend(spotted, arena, easeInOut((t - cue.firstLeap) / 0.4))
    case ..<cue.slowMotion: return arena
    case ..<cue.miss: return blend(arena, close, easeInOut((t - cue.slowMotion) / (cue.miss - cue.slowMotion)))
    case ..<cue.resume: return close
    case ..<(cue.groom + 0.5): return blend(close, arena, easeInOut((t - cue.resume) / (cue.groom + 0.5 - cue.resume)))
    default: return arena
    }
}

func mouseScene(_ t: Double) -> Shot {
    var shot = Shot()
    let cat = mouseCat(t)
    shot.catX = cat.x
    shot.pose = cat.pose
    shot.camera = mouseCamera(t)
    shot.behind = { ctx in drawHole(t, ctx: ctx) }
    if let mouse = mouseFigure(t) { shot.inFront = { ctx in drawMouse(mouse, ctx: ctx) } }

    let cue = MouseCue.self
    // Every landing thuds: a punch in, a shake and a puff of dust. The last one, on the miss, hardest.
    for landing in cue.landings + [cue.miss] where t >= landing {
        let big = landing == cue.miss
        shot.camera.zoom += punch(t, landing, big ? 0.14 : 0.06)
        shot.shake += shake(t, landing, big ? 26 : 14)
        let x = big ? MouseSpot.lastLanding : MouseSpot.block
        shot.dust.append(Burst(at: CGPoint(x: x + 64, y: ground), age: t - landing, seed: Int(landing * 10)))
    }
    // Every swat misses.
    for swat in cue.swats where t >= swat {
        let spot = CGPoint(x: MouseSpot.corner + 6, y: ground - 70)
        shot.pops.append(Pop(text: "miss", at: spot, age: t - swat, size: 16, colour: CGColor(gray: 0.5, alpha: 1)))
    }
    // The last leap in slow motion, with the lights down. They stay down through the sulk, and come back up
    // with the music.
    if t >= cue.slowMotion && t < cue.miss {
        shot.night = 0.3
        shot.speedLines = true
        shot.shake += ramp(t, cue.slowMotion, cue.miss, 0, 5, easeIn)
    } else if t >= cue.miss {
        shot.night = 0.35 * (1 - clamp01((t - cue.resume) / 0.3))
    }
    return shot
}

let mouseCaptions: [(Double, String)] = [
    (0.0, "my Mac has a\n*mouse* problem"),
    (MouseCue.chaseStart, "the chase\nis *on*"),
    (MouseCue.almost, "almost..."),
    (MouseCue.slowMotion, "*almost...*"),
    (MouseCue.hiss, "so close"),
    (MouseCue.walkHome, "should he ever\n*catch* it?"),
]

/// The captions in the pixel look, knocked by every landing and swat. They pulse on the kicks only once the
/// music is back.
let mousePixelCaptions = PixelCaptions(
    mouseCaptions,
    hits: (MouseCue.landings + [MouseCue.miss]).map { ($0, true) } + MouseCue.swats.map { ($0, false) },
    impacts: [MouseCue.slowMotion], pulseFrom: MouseCue.resume)

#endif

// MARK: - Sound

#if SOUND

/// The chase music's notes, in D minor, which shares its notes with the theme's F major. Bars of 4 chase beats.
enum ChaseScore {
    /// Dm, Bb, C and A, twice. The A major's C sharp pulls back to D each time round.
    static let chords = [[62, 65, 69], [58, 62, 65], [60, 64, 67], [57, 61, 64]]
    static let roots = [50, 46, 48, 45]
    /// A note on each half-beat: a repeated note that circles a chromatic neighbour, like a cartoon chase.
    static let melody = [
        [74, 74, 77, 74, 76, 74, 73, 74], [74, 74, 77, 74, 76, 74, 72, 70],
        [72, 72, 76, 72, 74, 72, 71, 72], [73, 76, 73, 76, 79, 76, 73, 69],
    ]
}

/// Adds a chase sound, cut short at the miss so the music stops dead there.
func addChase(_ track: Track, at: Double, length: Double, gain: Double, _ sound: (Double) -> Double) {
    guard at < MouseCue.miss else { return }
    track.add(at: at, length: min(length, MouseCue.miss - at), gain: gain, sound)
}

/// The chase: 8 bars on the speeding-up beats, with chord stabs on the off-beats. The hats double at the
/// fifth bar, the claps come on every beat for the last 2, the tune goes up an octave for the second time
/// round, and the last bar climbs in stabs and a snare roll.
func chase(_ parts: Set<Part>, into track: Track) {
    let beat = MouseCue.beat
    for n in 0..<32 {
        let bar = n / 4
        let t = beat(Double(n))
        if parts.contains(.drums) {
            let kick = glide(from: 160, to: 45, over: 0.08) >>> { $0 * exp(-$1 * 16) }
            addChase(track, at: t, length: 0.2, gain: 0.8, kick)
            if n % 2 == 1 || bar >= 6 {
                var noise = Noise(state: Seed.clap)
                var hp = 0.0
                addChase(track, at: t, length: 0.18, gain: 0.3) { u in
                    let n = noise.next()
                    defer { hp = n }
                    return (n - hp) * exp(-u * 22)
                }
            }
            for step in bar >= 4 ? [0.25, 0.5, 0.75] : [0.5] {
                var noise = Noise(state: Seed.hat)
                var hiss = 0.0
                addChase(track, at: beat(Double(n) + step), length: 0.05, gain: 0.1) { u in
                    let n = noise.next()
                    defer { hiss = n }
                    return (n - hiss) * exp(-u * 90)
                }
            }
            // The roll through the last 2 beats, louder each hit.
            for step in 0..<4 where n >= 30 {
                var noise = Noise(state: Seed.roll)
                var hp = 0.0
                let k = Double((n - 30) * 4 + step)
                addChase(track, at: beat(Double(n) + Double(step) / 4), length: 0.06, gain: 0.1 + 0.025 * k) { u in
                    let n = noise.next()
                    defer { hp = n }
                    return (n - hp) * exp(-u * 40)
                }
            }
        }
        for half in 0..<2 {
            let at = beat(Double(n) + Double(half) / 2)
            let length = beat(Double(n) + Double(half) / 2 + 0.5) - at
            if parts.contains(.bass) {
                let f = midi(ChaseScore.roots[bar % 4] + half * 12)
                addChase(track, at: at, length: length * 0.95, gain: 0.24) { u in
                    triangle(u * f) * min(1, u * 333) * exp(-u * 6)
                }
            }
            if parts.contains(.melody) {
                let f = midi(ChaseScore.melody[bar % 4][(n % 4) * 2 + half] + (bar >= 4 ? 12 : 0))
                addChase(track, at: at, length: length * 0.9, gain: 0.06) { u in
                    square(u * f * (1 + 0.004 * sin(u * 35))) * min(1, u * 200) * exp(-u * 5)
                }
            }
            // The last bar: the A chord stabbed on every half-beat, a semitone higher each time.
            if parts.contains(.chords) && bar == 7 {
                let rise = (n - 28) * 2 + half
                for note in ChaseScore.chords[3] {
                    let f = midi(note + 12 + rise)
                    addChase(track, at: at, length: length * 0.8, gain: 0.04) { u in
                        square(u * f, duty: 0.25) * min(1, u * 300) * exp(-u * 8)
                    }
                }
            }
        }
        // Stabs of the bar's chord on every off-beat, until the last bar takes over. Off the beat, they never
        // land with a swat's swipe, which together pushed the encoded peak over full scale.
        if parts.contains(.chords) && bar < 7 {
            let at = beat(Double(n) + 0.5)
            for note in ChaseScore.chords[bar % 4] {
                let f = midi(note + 12)
                addChase(track, at: at, length: beat(Double(n) + 1) - at, gain: 0.04) { u in
                    square(u * f, duty: 0.25) * min(1, u * 300) * exp(-u * 10)
                }
            }
        }
    }
    guard parts.contains(.transitions) else { return }
    // A crash as the chase starts and halfway, and a noise sweep up through the last bar into the cut.
    for (crash, gain) in [(beat(0), 0.16), (beat(16), 0.12)] {
        var noise = Noise(state: Seed.crash)
        var hp = 0.0
        addChase(track, at: crash, length: 1.4, gain: gain) { u in
            let n = noise.next()
            defer { hp = n }
            return (n - hp) * exp(-u * 3)
        }
    }
    var filter = LowPass()
    var riser = Noise(state: Seed.riser)
    let rise = MouseCue.miss - beat(28)
    addChase(track, at: beat(28), length: rise, gain: 0.3) { u in
        filter(riser.next(), cutoff: 300 + 7000 * pow(u / rise, 2)) * (u / rise)
    }
}

/// The mouse video's music: the theme's first bar, the chase from 2 seconds, silence from the miss, and the
/// theme's turnaround from 16 seconds, which climbs into the crash at the start of the loop as in every video.
func mouseSoundtrack(_ parts: Set<Part> = Set(Part.allCases)) -> Track {
    let track = Track(seconds: duration)
    let theme = music(parts)
    track.mix(theme, from: 0, length: MouseCue.chaseStart, at: 0)
    track.mix(theme, from: MouseCue.resume, length: duration - MouseCue.resume, at: MouseCue.resume)
    chase(parts, into: track)
    return track
}

extension Effects {
    /// A mouse's squeak: a quick chirp up and back down.
    func squeak(_ at: Double, _ pitch: Double = 1) {
        var phase = 0.0
        track.add(at: at, length: 0.09, gain: 0.16) { u in
            phase += pitch * (2600 + 900 * sin(.pi * u / 0.09)) / sampleRate
            return sin(2 * .pi * phase) * sin(.pi * u / 0.09)
        }
    }
    /// Tiny feet: soft ticks close together.
    func patter(_ from: Double, _ to: Double, gain: Double = 0.06) {
        var at = from
        while at < to {
            tick(at, gain: gain)
            at += 0.055
        }
    }
    /// The mouse skidding to a stop.
    func skid(_ at: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: 0.18, gain: 0.3) { u in
            filter(noise.next(), cutoff: 800 + 3500 * (1 - u / 0.18)) * sin(.pi * u / 0.18)
        }
    }
    /// A landing thud.
    func thud(_ at: Double, gain: Double = 0.9) {
        track.add(at: at, length: 0.3, gain: gain, glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
        tick(at, gain: 0.4)
    }
    /// A hiss: bright noise that swells in fast and dies away.
    func hiss(_ at: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: 0.6, gain: 0.32) { u in
            let n = noise.next()
            return (n - filter(n, cutoff: 2500)) * min(1, u * 25) * exp(-u * 4)
        }
    }
    /// A low grumble, pulsing about 30 times a second.
    func growl(_ at: Double, length: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: length, gain: 2.2) { u in
            let pulse = pow(0.5 + 0.5 * sin(2 * .pi * 30 * u), 2)
            return filter(noise.next(), cutoff: 420) * pulse * min(1, u * 6) * min(1, (length - u) * 4)
        }
    }
    /// The dramatic sting: dun, dun, DUN, in square waves an octave apart, with a timpani thud under each.
    func sting(_ at: Double) {
        for (offset, note, length) in [(0.0, 62, 0.2), (0.25, 62, 0.2), (0.5, 58, 1.2)] {
            let f = midi(note)
            let long = length > 1
            track.add(at: at + offset, length: length, gain: 0.11) { u in
                let wobble = long ? 1 + 0.01 * sin(u * 34) * min(1, u * 2) : 1
                let tone = square(u * f * wobble) + 0.7 * square(u * f / 2 * wobble)
                return tone * min(1, u * 300) * (long ? exp(-u * 1.6) : 1)
            }
            track.add(
                at: at + offset, length: 0.4, gain: long ? 0.7 : 0.45,
                glide(from: 110, to: 55, over: 0.3) >>> { $0 * exp(-$1 * 9) })
        }
    }

    /// The mouse video's sound effects.
    func mouse() {
        let cue = MouseCue.self
        // The opening: a squeak on the first frame, the cat stops grooming and spots the mouse, and the
        // mouse freezes with a higher squeak.
        squeak(0, 1)
        tick(cue.stopsGrooming, gain: 0.15)
        whoosh(cue.spots - 0.05, length: 0.2, gain: 0.3)
        pop(cue.spots, 0.8)
        for i in 0..<5 { tick(cue.spots + 0.1 + Double(i) * 0.12, gain: 0.1) }
        squeak(cue.mouseFreezes, 1.25)
        squeak(cue.mouseFreezes + 0.1, 1.35)
        whoosh(cue.firstLeap, length: 0.45, gain: 0.4)
        patter(cue.bolt, cue.bolt + 0.75)

        // The chase: thuds where the cat lands in front of the hole, a swipe for every swat, and the mouse's
        // skids and scurries.
        for landing in cue.landings { thud(landing) }
        for swat in cue.swats {
            swipe(swat)
            if !cue.dodges.contains(swat) { squeak(swat + 0.05, 1.4) }
        }
        for (dodge, landing) in zip(cue.dodges, cue.landings.dropFirst()) {
            squeak(dodge + 0.03, 1.2)
            patter(dodge, landing - 0.3)
            skid(landing - 0.05)
            patter(landing + 0.12, landing + 0.4)
        }
        for (leap, landing) in zip(cue.leaps, cue.landings.dropFirst()) {
            whoosh(leap, length: landing - leap + 0.05, gain: 0.35)
        }
        patter(cue.landings[2] + 0.1, cue.landings[2] + 0.35)
        patter(cue.climb, cue.offCat, gain: 0.05)
        squeak(cue.climb + 0.4, 1.5)

        // The last leap in slow motion, the miss, and the sulk.
        whoosh(cue.slowMotion - 0.1, length: cue.miss - cue.slowMotion + 0.1, gain: 0.4)
        thud(cue.miss, gain: 1.0)
        sting(cue.miss)
        track.add(
            at: cue.holeCloses, length: 0.14, gain: 0.25,
            glide(from: 1400, to: 300, over: 0.12) >>> { $0 * exp(-$1 * 18) })
        growl(cue.miss + 0.6, length: 0.4)
        hiss(cue.hiss)
        growl(cue.hiss + 0.6, length: 0.4)
        sigh(cue.resume)

        // The loop: the hole opens behind the cat's back, eyes glint, and the mouse scurries out.
        pop(cue.holeOpens, 0.7)
        blip(cue.eyes, 96, gain: 0.07)
        blip(cue.eyes + 0.06, 100, gain: 0.07)
        patter(cue.emerge, duration - 0.05, gain: 0.05)
    }
}

#endif
