// The phase video, made 2026-12-11: ginger is going through a phase. He and his sister, the calico, play the pop
// punk theme in sound/rock.swift on the Dock: she drums, he plays guitar. On the chorus drop he leaps and lands emo,
// with a side fringe and eyeliner, and she gives him a flat look. It loops every 16 seconds, so the phase comes round
// again.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Ginger and his sister play pop punk, and he goes emo on the drop.
struct PhaseVideo: Video {
    let name = "phase"
    let length = RockScore.length
    #if PICTURE
    func scene(_ t: Double) -> Shot { phaseScene(t) }
    var captions: [(Double, String)] { phaseCaptionLines }
    var pixelCaptions: PixelCaptions? { phasePixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.phase() }
    func musicParts(_ parts: Set<Part>) -> Track { rockTheme(parts) }
    var barLines: [Double] {
        Array(stride(from: 0, to: RockScore.length, by: RockScore.barLength)) + [RockScore.stop]
    }
    #endif
}

/// Every moment the picture and the sound share, from the pop punk theme's form.
enum PhaseCue {
    /// He scoops up his guitar on the snare pickup into the verse.
    static let pickup = RockScore.barLength + 6 * RockScore.eighth
    static let verse = Double(RockScore.verse) * RockScore.barLength
    static let preChorus = Double(RockScore.preChorus) * RockScore.barLength
    /// The band stops. He holds still, then leaps on the snare roll's second half.
    static let stop = RockScore.stop
    static let leap = RockScore.stop + RockScore.beat
    /// He lands emo on the chorus.
    static let drop = Double(RockScore.chorus) * RockScore.barLength
    static let bandName = drop + 2 * RockScore.barLength
    /// The tom fill into the loop.
    static let fill = Double(RockScore.tag) * RockScore.barLength + 4 * RockScore.eighth
    /// He flicks his fringe out of his eye.
    static let flicks = [bandName, fill]
    static let crashes = RockScore.drums.filter(\.isCrash).map(\.at)
}

#if PICTURE

// MARK: - The band

/// The calico's place on the Dock, behind her kit, and ginger's, beside it. Left edges of their frames.
let phaseHerX = 66.0
let phaseGingerX = 166.0

/// Frame 0's camera and the chorus's: both cats and the whole kit, high enough that their faces sit above TikTok's
/// buttons.
let phaseWide = Camera(x: 162, zoom: 1.5, feet: 1000, below: 300)
/// The verse eases in a little.
let phaseMid = Camera(x: 172, zoom: 1.62, feet: 1030, below: 280)
/// The pre-chorus pushes in on ginger.
let phaseClose = Camera(x: 246, zoom: 2.1, feet: 1150, below: 200)

/// One piece of the kit: its sprite, its left edge in points, and the hits that bounce it.
struct PhaseDrum {
    let sprite: String
    let x: Double
    let hits: [Double]
    /// A cymbal rocks on its stand. A drum squashes.
    var rocks = false
}

/// The kit, back to front, round the calico. The crash and hi-hat on her left, the snare, the kick in front of her,
/// and the tom between her and ginger.
let phaseKit: [PhaseDrum] = {
    func hits(_ drums: [RockHit.Drum]) -> [Double] {
        RockScore.drums.filter { drums.contains($0.drum) }.map(\.at)
    }
    return [
        PhaseDrum(sprite: "phase-crash", x: 28, hits: hits([.crash, .crashHigh]), rocks: true),
        PhaseDrum(sprite: "phase-hihat", x: 46, hits: hits([.hat, .hatLoose]), rocks: true),
        PhaseDrum(sprite: "phase-snare", x: 70, hits: hits([.snare, .snareSoft])),
        PhaseDrum(sprite: "phase-tom", x: 150, hits: hits([.tom])),
        PhaseDrum(sprite: "phase-kick", x: 102, hits: hits([.kick])),
    ]
}()

/// The kit, in front of the calico and behind ginger.
struct PhaseKit: Layer {
    var depth: Depth { .cats }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        for drum in phaseKit {
            let image = sprite(drum.sprite)
            let w = Double(image.width) * spritePixel
            let h = Double(image.height) * spritePixel
            // The latest hit, and the one at the loop's start for the frames just after it.
            let since = drum.hits.filter { $0 <= t }.map { t - $0 }.min() ?? 1
            let kick = exp(-since * 18)
            ctx.saveGState()
            ctx.translateBy(x: drum.x + w / 2, y: ground)
            if drum.rocks {
                ctx.rotate(by: 0.06 * kick * sin(since * 40))
            } else {
                ctx.scaleBy(x: 1 + 0.06 * kick, y: 1 - 0.1 * kick)
            }
            ctx.interpolationQuality = .none
            drawImage(image, in: CGRect(x: -w / 2, y: -h, width: w, height: h), ctx: ctx)
            ctx.restoreGState()
        }
    }
}

// MARK: - The cats

/// The drum hits the calico plays with her paws: everything but the cymbals.
let phaseDrumHits = RockScore.drums.filter { !$0.isCrash && $0.drum != .hat && $0.drum != .hatLoose }.map(\.at)

/// The calico: a paw down on every drum hit, a swat at the crash on her left, and a flat look once he goes emo.
func phaseCalico(_ t: Double) -> Pose {
    let cue = PhaseCue.self
    // The crash on frame 0 swats in from the end of the loop.
    for crash in cue.crashes + [RockScore.length] {
        if let frame = clipFrame(swatClip.0, swatClip.1, t - crash + swatHitsAfter) {
            return Pose(animation: "swat-left", frame: frame)
        }
    }
    let played = phaseDrumHits.filter { $0 <= t }
    let since = t - (played.last ?? 0)
    let eyes: Eyes =
        t >= cue.drop ? .named("fed-up") : t >= cue.preChorus ? .gaze(1, 0) : .named("happy")
    return Pose(animation: "knead", frame: played.count % 2, eyes: eyes, lift: hop(since, height: 1))
}

/// Ginger's pose, and whether he has gone emo.
func phaseGinger(_ t: Double) -> (pose: Pose, emo: Bool) {
    let cue = PhaseCue.self
    let beat = RockScore.beat
    let eighth = RockScore.eighth
    let onBeat = (t / beat).rounded(.down) * beat
    // Bopping to his sister's drums, then down for the guitar.
    if t < cue.pickup { return (Pose(animation: "sit", eyes: .gaze(-1, 0), lift: hop(t - onBeat, height: 2)), false) }
    if t < cue.verse { return (Pose(animation: "crouch"), false) }
    // Strumming on the beats, happy. Then harder, eyes shut, through the pre-chorus.
    if t < cue.preChorus {
        let pose = Pose(
            animation: "knead", frame: Int(t / beat) % 2, eyes: .named("happy"), lift: hop(t - onBeat, height: 2))
        return (pose, false)
    }
    if t < cue.stop {
        let pose = Pose(
            animation: "knead", frame: Int(t / eighth) % 2, eyes: .named("closed"), lift: hop(t - onBeat, height: 3))
        return (pose, false)
    }
    // The band stops, and so does he. Then the leap.
    if t < cue.leap { return (Pose(animation: "sit", eyes: .named("hunting")), false) }
    if t < cue.drop {
        return (Pose(animation: "leap", lift: arc((t - cue.leap) / (cue.drop - cue.leap), height: 16)), false)
    }
    // Emo: strumming 8ths and headbanging on every beat, fed up with everything.
    let pose = Pose(
        animation: "knead", frame: Int(t / eighth) % 2, eyes: .named("fed-up"), lift: hop(t - onBeat, height: 3))
    return (pose, true)
}

/// The guitar: on the Dock at his feet, then scooped up across him on the pickup.
func drawPhaseGuitar(catX: Double, lift: Double, t: Double, ctx: CGContext) {
    let p = spritePixel
    let lying = (x: catX + 6 * p, y: ground - 5 * p, angle: 0.0)
    let held = (x: catX + 11 * p, y: ground - 8 * p - lift * p, angle: -24.0)
    let u = easeInOut(clamp01((t - PhaseCue.pickup) / (PhaseCue.verse - PhaseCue.pickup)))
    let hop = sin(.pi * u) * 6 * p
    ctx.saveGState()
    ctx.translateBy(x: lerp(lying.x, held.x, u), y: lerp(lying.y, held.y, u) - hop)
    ctx.rotate(by: lerp(lying.angle, held.angle, u) * .pi / 180)
    ctx.interpolationQuality = .none
    // The body's middle, 4.5 by 5 sprite pixels in, is the pivot.
    drawImage(sprite("phase-guitar"), in: CGRect(x: -4.5 * p, y: -5 * p, width: 28 * p, height: 10 * p), ctx: ctx)
    ctx.restoreGState()
}

/// 2 coloured stage lights from the top of the frame, in video pixels, brighter on each kick.
struct PhaseLights: Layer {
    var depth: Depth { .screen }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let kicks = RockScore.drums.filter { $0.drum == .kick && $0.at <= t }
        let pulse = exp(-(t - (kicks.last?.at ?? 0)) * 8)
        let beams: [(from: Double, to: Double, colour: (Double, Double, Double))] = [
            (150, 420, (1, 0.3, 0.75)), (930, 640, (0.3, 0.8, 1)),
        ]
        ctx.saveGState()
        ctx.setBlendMode(.screen)
        for beam in beams {
            let (r, g, b) = beam.colour
            ctx.setFillColor(CGColor(srgbRed: r, green: g, blue: b, alpha: 0.16 + 0.1 * pulse))
            ctx.beginPath()
            ctx.move(to: CGPoint(x: beam.from - 30, y: -20))
            ctx.addLine(to: CGPoint(x: beam.from + 30, y: -20))
            ctx.addLine(to: CGPoint(x: beam.to + 230, y: 2000))
            ctx.addLine(to: CGPoint(x: beam.to - 230, y: 2000))
            ctx.closePath()
            ctx.fillPath()
        }
        ctx.restoreGState()
    }
}

// MARK: - The scene

func phaseCamera(_ t: Double) -> Camera {
    let cue = PhaseCue.self
    func mix(_ a: Camera, _ b: Camera, _ u: Double) -> Camera {
        let u = easeInOut(clamp01(u))
        return Camera(
            x: lerp(a.x, b.x, u), zoom: lerp(a.zoom, b.zoom, u), feet: lerp(a.feet, b.feet, u),
            below: lerp(a.below, b.below, u))
    }
    var camera =
        t < cue.preChorus
        ? mix(phaseWide, phaseMid, (t - cue.verse) / (cue.preChorus - cue.verse))
        : t < cue.drop ? mix(phaseMid, phaseClose, (t - cue.preChorus) / 1.5) : phaseWide
    let punches = cue.crashes.map { punch(t, $0, $0 == cue.drop ? 0.08 : 0.02) }.reduce(0, +)
    camera.zoom *= 1 + punches
    return camera
}

func phaseScene(_ t: Double) -> Shot {
    let cue = PhaseCue.self
    var shot = Shot()
    let ginger = phaseGinger(t)
    shot.catX = phaseGingerX
    shot.pose = ginger.pose
    shot.camera = phaseCamera(t)
    shot.shake = shake(t, cue.drop, 26) + cue.crashes.map { shake(t, $0, 6) }.reduce(0, +)
    shot.flash = t >= cue.drop ? 0.55 * exp(-(t - cue.drop) * 10) : 0

    shot.add(RowCat(coat: .calico, x: phaseHerX, pose: phaseCalico(t)))
    shot.add(PhaseKit())
    let lift = ginger.pose.lift
    let flicked = cue.flicks.contains { t >= $0 && t < $0 + 0.12 }
    shot.draw(.front) { ctx in
        if ginger.emo {
            let y = ground - 32 * spritePixel - (lift + (flicked ? 1 : 0)) * spritePixel
            drawSprite("phase-fringe", x: phaseGingerX, y: y, ctx: ctx)
        }
        drawPhaseGuitar(catX: phaseGingerX, lift: lift, t: t, ctx: ctx)
    }
    if t >= cue.drop && t < cue.drop + 0.5 {
        shot.add(Dust(at: CGPoint(x: phaseGingerX + 40, y: ground), age: t - cue.drop, seed: 11))
        shot.add(Dust(at: CGPoint(x: phaseGingerX + 90, y: ground), age: t - cue.drop, seed: 12))
    }
    if t >= cue.drop {
        shot.night = 0.3
        shot.add(PhaseLights())
    }
    shot.look = Look(grade: .day, bloom: 0.15, grain: 0.03)
    return shot
}

// MARK: - Captions

let phaseCaptionLines: [(Double, String)] = [
    (0, "my cat is going\nthrough a *phase*"),
    (4, ""),
    (PhaseCue.drop, "it's *not*\na phase, mum"),
    (PhaseCue.bandName, "band name?"),
    // Nothing, so the last caption squashes out before the loop's.
    (RockScore.length - 0.25, ""),
]

/// The crashes jolt the captions. The kick pulse is for the 120 bpm theme, so it is off.
let phasePixelCaptions = PixelCaptions(
    phaseCaptionLines, hits: PhaseCue.crashes.map { ($0, $0 == PhaseCue.drop) }, impacts: [PhaseCue.drop],
    pulseFrom: RockScore.length + 1)

#endif

#if SOUND

// MARK: - Sound effects

extension Effects {
    func phase() {
        let cue = PhaseCue.self
        whoosh(cue.pickup, length: cue.verse - cue.pickup, gain: 0.2)
        whoosh(cue.leap, length: cue.drop - cue.leap, gain: 0.35)
        track.add(at: cue.drop, length: 0.3, gain: 0.8, glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
    }
}

#endif
