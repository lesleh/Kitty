// The band video, made 2026-12-10: did you know you can get free instrument samples? Ginger jams on the Dock to the
// theme played by the band in sound/band.swift. Each of the band's 13 instruments lands in a pile round him as it
// starts to play, from the bass drum on frame 0 to the horn in the turnaround. On the drop he leaps. On the snare fill
// at the end every instrument flies off, and the bass drum lands again on frame 0.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Ginger jams as the band's instruments land round him, one by one.
struct BandVideo: Video {
    let name = "band"
    #if PICTURE
    func scene(_ t: Double) -> Shot { bandScene(t) }
    var captions: [(Double, String)] { bandCaptionLines }
    var pixelCaptions: PixelCaptions? { bandPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.band() }
    func musicParts(_ parts: Set<Part>) -> Track { bandSoundtrack(parts) }
    #endif
}

/// Every moment the picture and the sound share. Each instrument lands when it starts to play.
enum BandCue {
    static let bassDrum = 0.0
    static let snare = 0.5
    static let tambourine = 1.0
    /// Ginger lands from the leap that ends the loop.
    static let landing = 0.5
    static let doubleBass = 2.0
    /// The chords start on the piano's off-beats, and the triangle joins them. Then the marimba lands on the piano.
    static let piano = 4.0
    static let triangle = 4.5
    static let marimba = 6.0
    /// The tune starts on the xylophone and plucked violins.
    static let xylophone = 8.0
    static let violin = 8.5
    /// He plays air drums through the lift, a paw a beat.
    static let airDrums = 8.0
    /// The trumpet takes the tune, and the violins' pad comes in.
    static let trumpet = 10.0
    /// He wiggles through the snare build.
    static let build = 12.0
    /// The harp plays the hush.
    static let harp = Music.breakdown
    /// He leaps on the drop, as the crash cymbal lands.
    static let cymbal = Music.drop
    static let drop = Music.drop
    static let jumpLands = 14.5
    /// The horn stabs through the turnaround, with a swat on each.
    static let horn = 16.0
    static let stabs = [16.0, 17.0, 18.0, 19.0]
    /// On the snare fill every instrument flies off, and he leaps into frame 0.
    static let liftOff = 19.5
    static let takeOff = 19.75
    static let landings = [
        bassDrum, snare, tambourine, doubleBass, piano, triangle, marimba, xylophone, violin, trumpet, harp, cymbal,
        horn,
    ]
}

#if PICTURE

// MARK: - The pile

/// Ginger's place on the Dock, between the drums and the piano.
let bandGingerX = 128.0

/// Frame 0's camera and the end's: close on ginger and the bass drum.
let bandClose = Camera(x: 180, zoom: 1.8, feet: 1440, below: 60)
/// The double bass, the drums, ginger and the piano.
let bandMid = Camera(x: 200, zoom: 1.4, feet: 1340, below: 160)
/// The whole pile, from the harp to the horn. The screenshot's left edge is at 0, so the pile starts there.
let bandWide = Camera(x: 192, zoom: 1.25, feet: 1280, below: 260)

/// One instrument in the pile: where it rests, when it lands, and when it bounces with its part.
struct BandProp {
    let sprite: String
    /// Its left edge, and how far above the Dock its bottom edge rests, in points.
    let x: Double
    let rest: Double
    let lands: Double
    /// Degrees it leans, about the middle of its bottom edge. Negative leans left.
    var lean = 0.0
    var hits: [Double] = []
}

/// Times from `from` to the lift-off, `every` apart, but not in the hush.
func bandBeats(from: Double, every: Double = Score.beat) -> [Double] {
    stride(from: from, to: BandCue.liftOff, by: every).filter { !(Music.breakdown..<Music.drop).contains($0) }
}

/// The tune's notes from `from`, which the tune's instruments bounce to.
func bandTuneNotes(from: Double) -> [Double] {
    (0..<Score.form.count).flatMap { Score.tune(bar: $0).map(\.at) }.filter {
        $0 >= from && $0 < BandCue.liftOff && !(Music.breakdown..<Music.drop).contains($0)
    }
}

/// The pile, back to front. Each instrument rests on the Dock or on one that landed before it, in 2 towers.
let bandProps: [BandProp] = {
    let cue = BandCue.self
    return [
        BandProp(
            sprite: "band-harp", x: 12, rest: 0, lands: cue.harp,
            hits: Array(stride(from: cue.harp, to: cue.drop, by: 0.25))),
        BandProp(sprite: "band-violin", x: 10, rest: 0, lands: cue.violin, lean: -8, hits: bandTuneNotes(from: 8)),
        BandProp(
            sprite: "band-double-bass", x: 34, rest: 0, lands: cue.doubleBass, lean: 6,
            hits: bandBeats(from: cue.doubleBass)),
        BandProp(sprite: "band-bass-drum", x: 74, rest: 0, lands: cue.bassDrum, hits: bandBeats(from: 0)),
        BandProp(sprite: "band-snare", x: 74, rest: 56, lands: cue.snare, hits: bandBeats(from: 0.5, every: 1)),
        BandProp(sprite: "band-tambourine", x: 82, rest: 92, lands: cue.tambourine, hits: bandBeats(from: 1.25)),
        BandProp(sprite: "band-triangle", x: 84, rest: 128, lands: cue.triangle, hits: [6, 8, 10]),
        // The crash cymbal on a tall stand behind ginger, its plate above his head.
        BandProp(sprite: "band-cymbal", x: 168, rest: 0, lands: cue.cymbal),
        BandProp(sprite: "band-piano", x: 244, rest: 0, lands: cue.piano, hits: bandBeats(from: 4.25)),
        BandProp(sprite: "band-marimba", x: 236, rest: 64, lands: cue.marimba, hits: bandBeats(from: 6, every: 0.25)),
        BandProp(sprite: "band-xylophone", x: 242, rest: 108, lands: cue.xylophone, hits: bandTuneNotes(from: 8)),
        BandProp(sprite: "band-trumpet", x: 238, rest: 136, lands: cue.trumpet, hits: bandTuneNotes(from: 10)),
        BandProp(sprite: "band-horn", x: 242, rest: 168, lands: cue.horn, hits: cue.stabs),
    ]
}()

/// The beats from the drop, when the whole pile bounces.
let bandPileBeats = Array(stride(from: BandCue.drop, to: BandCue.liftOff, by: Score.beat))

/// How long an instrument falls for, from above the frame.
let bandFall = 0.3

/// A prop's rectangle as it rests, in points.
func bandRest(_ prop: BandProp) -> CGRect {
    let image = sprite(prop.sprite)
    let w = Double(image.width) * spritePixel
    let h = Double(image.height) * spritePixel
    return CGRect(x: prop.x, y: ground - prop.rest - h, width: w, height: h)
}

/// How far above its rest a prop is: falling in before it lands, and flying off on the snare fill. The bass drum
/// goes first, so it can fall back in for frame 0.
func bandHeight(_ prop: BandProp, index: Int, t: Double) -> Double? {
    let isBassDrum = prop.lands == 0
    if isBassDrum && t >= duration - bandFall { return 520 * (1 - easeIn((t - duration + bandFall) / bandFall)) }
    if t >= BandCue.liftOff {
        let start = BandCue.liftOff + (isBassDrum ? 0 : 0.02 * Double(index))
        let length = isBassDrum ? 0.18 : 0.35
        guard t < start + length else { return nil }
        return t < start ? 0 : 1200 * easeIn((t - start) / length)
    }
    let since = t - prop.lands
    if since < -bandFall { return nil }
    return since < 0 ? 520 * (1 - easeIn(1 + since / bandFall)) : 0
}

/// The instruments on the Dock, behind the cats, and in front of them as they fall.
struct BandPile: Layer {
    let depth: Depth
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        for (i, prop) in bandProps.enumerated() {
            guard let height = bandHeight(prop, index: i, t: t) else { continue }
            if (height > 0) != (depth == .front) { continue }
            drawBandProp(prop, height: height, t: t, ctx: ctx)
        }
    }
}

func drawBandProp(_ prop: BandProp, height: Double, t: Double, ctx: CGContext) {
    let rest = bandRest(prop)
    // Frame 0's bass drum lands at the end too, so its squash runs from the end into the start.
    let since = prop.lands == 0 && t > duration / 2 ? t - duration : t - prop.lands
    var squashX = 1.0
    var squashY = 1.0
    if since >= 0 && since < 0.4 && height == 0 {
        let s = 0.22 * exp(-since * 10) * cos(since * 28)
        squashY -= s
        squashX += s * 0.6
    }
    var kick = 0.0
    for hit in prop.hits + bandPileBeats where t >= hit && t - hit < 0.3 && t >= prop.lands + 0.3 {
        kick = max(kick, exp(-(t - hit) * 16))
    }
    squashY *= 1 - 0.1 * kick
    squashX *= 1 + 0.06 * kick

    ctx.saveGState()
    ctx.translateBy(x: rest.midX, y: rest.maxY - height)
    ctx.rotate(by: prop.lean * .pi / 180)
    ctx.scaleBy(x: squashX, y: squashY)
    ctx.interpolationQuality = .none
    drawImage(
        sprite(prop.sprite), in: CGRect(x: -rest.width / 2, y: -rest.height, width: rest.width, height: rest.height),
        ctx: ctx)
    ctx.restoreGState()
}

/// A shadow on the Dock under each instrument falling onto it, growing as it nears.
struct BandShadows: Layer {
    var depth: Depth { .desktop }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        for (i, prop) in bandProps.enumerated() where prop.rest == 0 {
            guard let height = bandHeight(prop, index: i, t: t), height > 0, height < 520 else { continue }
            let u = 1 - height / 520
            let rest = bandRest(prop)
            let w = rest.width * lerp(0.3, 1, u)
            ctx.setFillColor(CGColor(gray: 0, alpha: 0.4 * u))
            ctx.fillEllipse(in: CGRect(x: rest.midX - w / 2, y: ground - 5, width: w, height: 10))
        }
    }
}

// MARK: - The cat

/// Ginger's place and pose at `t`.
func bandCat(_ t: Double) -> (x: Double, pose: Pose) {
    let cue = BandCue.self
    let x = bandGingerX
    // The leap from the end into the start.
    let leapTime = t < cue.landing ? t + duration : t
    if leapTime >= cue.takeOff {
        let u = (leapTime - cue.takeOff) / (duration + cue.landing - cue.takeOff)
        return (x, Pose(animation: "leap", lift: arc(u, height: 14)))
    }
    if t < cue.landing + 0.1 { return (x, Pose(animation: "crouch")) }

    let beat = (t / Score.beat).rounded(.down) * Score.beat
    let bop = hop(t - beat, height: 2)
    /// A glance at each instrument as it lands, then back to `eyes`.
    func glance(_ eyes: Eyes) -> Eyes {
        for prop in bandProps where t >= prop.lands && t < prop.lands + 0.6 && prop.lands > 0 {
            let rest = bandRest(prop)
            return .gaze(rest.midX > x + 64 ? 1 : -1, rest.minY < ground - 100 ? -1 : 0)
        }
        return eyes
    }

    // Bopping to the drums and bass, then kneading to the marimba, then eyes shut to the piano.
    if t < cue.marimba { return (x, Pose(animation: "sit", eyes: glance(.named("happy")), lift: bop)) }
    if t < cue.piano {
        return (x, Pose(animation: "knead", frame: Int(t / Score.beat) % 2, eyes: glance(.named("happy"))))
    }
    if t < cue.airDrums - swatHitsAfter {
        return (x, Pose(animation: "sit", eyes: glance(.named("closed")), lift: bop))
    }
    // Air drums: a swat on every beat, left paw then right.
    if t < cue.build {
        let k = ((t + swatHitsAfter - cue.airDrums) / Score.beat).rounded(.down)
        let since = t + swatHitsAfter - cue.airDrums - k * Score.beat
        let frame = clipFrame(swatClip.0, swatClip.1, since) ?? 0
        return (x, Pose(animation: Int(k) % 2 == 0 ? "swat-left" : "swat-right", frame: frame))
    }
    // A wiggle through the snare build, then still for the harp.
    if t < cue.harp { return (x, Pose(animation: "crouch", frame: Int(t / 0.125) % 2)) }
    if t < cue.drop { return (x, Pose(animation: "sit", eyes: glance(.named("closed")))) }
    // The leap on the drop.
    if t < cue.jumpLands {
        return (x, Pose(animation: "leap", lift: arc((t - cue.drop) / (cue.jumpLands - cue.drop), height: 18)))
    }
    if t < cue.jumpLands + 0.15 { return (x, Pose(animation: "crouch")) }
    // Bopping with a heart, and a swat on each horn stab.
    for stab in cue.stabs {
        if let frame = clipFrame(swatClip.0, swatClip.1, t - stab + swatHitsAfter) {
            return (x, Pose(animation: "swat-right", frame: frame))
        }
    }
    if t < cue.liftOff - 0.15 {
        return (
            x, Pose(animation: "sit", eyes: glance(.named("happy")), effects: ["heart"], lift: hop(t - beat, height: 4))
        )
    }
    return (x, Pose(animation: "crouch", frame: Int(t / 0.125) % 2))
}

// MARK: - The scene

/// The camera: close on the bass drum and ginger, out as the pile grows, and back in for the loop.
func bandCamera(_ t: Double) -> Camera {
    let cue = BandCue.self
    func mix(_ a: Camera, _ b: Camera, _ u: Double) -> Camera {
        let u = easeInOut(clamp01(u))
        return Camera(
            x: lerp(a.x, b.x, u), zoom: lerp(a.zoom, b.zoom, u), feet: lerp(a.feet, b.feet, u),
            below: lerp(a.below, b.below, u))
    }
    let back = cue.liftOff - 0.25
    var camera =
        t < 4.5
        ? mix(bandClose, bandMid, (t - 1.5) / 2)
        : t < back ? mix(bandMid, bandWide, (t - 6.5) / 1.5) : mix(bandWide, bandClose, (t - back) / 0.75)
    let punches = cue.landings.map { punch(t, $0, $0 == cue.drop ? 0.08 : 0.025) }.reduce(0, +)
    camera.zoom *= 1 + punches + punch(t, cue.jumpLands, 0.03)
    return camera
}

func bandScene(_ t: Double) -> Shot {
    let cue = BandCue.self
    var shot = Shot()
    (shot.catX, shot.pose) = bandCat(t)
    shot.camera = bandCamera(t)
    shot.shake =
        shake(t, cue.drop, 26) + shake(t, cue.jumpLands, 8)
        + cue.landings.map { shake(t, $0, $0 == 0 ? 10 : 5) }.reduce(0, +)
    shot.flash = t >= cue.drop ? 0.55 * exp(-(t - cue.drop) * 10) : 0

    shot.add(BandShadows())
    shot.add(BandPile(depth: .cats))
    shot.add(BandPile(depth: .front))
    for prop in bandProps where prop.rest == 0 && t >= prop.lands && t < prop.lands + 0.5 {
        let rest = bandRest(prop)
        shot.add(Dust(at: CGPoint(x: rest.minX, y: ground), age: t - prop.lands, seed: Int(prop.lands * 10)))
        shot.add(Dust(at: CGPoint(x: rest.maxX, y: ground), age: t - prop.lands, seed: Int(prop.lands * 10) + 1))
    }
    for at in [cue.landing, cue.jumpLands] where t >= at && t < at + 0.5 {
        shot.add(Dust(at: CGPoint(x: shot.catX + 40, y: ground), age: t - at, seed: Int(at * 7)))
        shot.add(Dust(at: CGPoint(x: shot.catX + 90, y: ground), age: t - at, seed: Int(at * 7) + 1))
    }
    if t >= cue.drop {
        for (i, x) in [100.0, 150, 60, 210].enumerated() {
            shot.add(Confetti(at: CGPoint(x: x, y: ground - 40), age: t - cue.drop - Double(i) * 0.05, seed: 40 + i))
        }
    }
    shot.look = Look(grade: .day, bloom: 0.15, grain: 0.03)
    return shot
}

// MARK: - Captions

let bandCaptionLines: [(Double, String)] = [
    (0, "did you know\nyou can get *free*\ninstrument\nsamples?"),
    (4.5, ""),
    (BandCue.drop, "i will be using\n*all* of them"),
    // Nothing, so the last caption squashes out before the loop's.
    (duration - 0.25, ""),
]

let bandPixelCaptions = PixelCaptions(
    bandCaptionLines,
    hits: BandCue.landings.filter { $0 != BandCue.drop }.map { ($0, false) } + [(BandCue.drop, true)],
    impacts: [BandCue.drop], style: .box)

#endif

#if SOUND

// MARK: - Music

/// The band theme, with each part coming in as its first instrument lands.
func bandSoundtrack(_ parts: Set<Part>) -> Track {
    let cue = BandCue.self
    let lineup = BandLineup(
        drums: cue.bassDrum, bass: cue.doubleBass, chords: cue.marimba, tune: cue.xylophone, trumpet: cue.trumpet,
        piano: cue.piano, pad: cue.trumpet)
    return bandTheme(parts, lineup: lineup)
}

// MARK: - Sound effects

extension Effects {
    func band() {
        let cue = BandCue.self
        for at in cue.landings where at > 0 && at != cue.drop { thud(at, gain: 0.5) }
        thud(cue.landing, gain: 0.5)
        whoosh(cue.drop, length: cue.jumpLands - cue.drop, gain: 0.3)
        thud(cue.jumpLands, gain: 0.8)
        whoosh(cue.liftOff, length: duration - cue.liftOff, gain: 0.35)
    }
}

#endif
