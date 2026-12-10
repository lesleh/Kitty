// The band video, made 2026-12-10: me when I find out real instrument samples are free. The first bar is the old
// chiptune theme on a Game Boy green desktop. Then a drum lands, the colour bursts out of it, and the band in
// sound/band.swift takes over the chiptune one part a bar, as each instrument lands: drums, double bass, piano,
// trumpet. Then it goes overboard, with violins, a cowbell, a gong and an anvil on the drop. Then the cursor drags the
// whole 5 GB pile into the Trash, the picture and the music crunch back to Game Boy and chiptune, and it starts over.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Ginger finds out about the free samples and uses every one of them.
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

/// Every moment the picture and the sound share.
enum BandCue {
    /// Ginger lands from frame 0's leap and bops to the chiptune.
    static let landing = 0.5
    /// A drum lands, the colour bursts out of it, and the band takes over the drums. He does zoomies.
    static let drum = 2.0
    static let zoomies = 2.3
    static let turn = 2.95
    static let home = 3.6
    /// Then the band takes over a part a bar, as its instrument lands. After the trumpet, no chiptune is left.
    static let doubleBass = 4.0
    static let piano = 6.0
    static let trumpet = 8.0
    /// Then instruments the chiptune never had.
    static let violin = 10.0
    static let cowbell = 11.0
    static let gong = 12.0
    /// Each instrument's landing, before the anvil.
    static let landings = [drum, doubleBass, piano, trumpet, violin, cowbell, gong]
    static let windUp = 12.5
    /// His paw hits the gong, which fills the hush.
    static let swat = Music.breakdown
    static let lookUp = 13.25
    static let anvilFalls = 13.75
    static let jump = 13.85
    /// The anvil lands.
    static let drop = Music.drop
    static let onAnvil = 14.5
    static let cursorIn = 17.0
    /// The cursor draws a selection box round the pile, then lets go.
    static let select = 17.5
    static let selected = 17.85
    /// The cursor grabs the pile and drags it to the Trash, and the anvil leaves from under him.
    static let grab = 18.0
    static let plop = 18.25
    static let binned = 19.0
    static let crouch = 19.5
    /// He leaps, and is mid-leap on frame 0.
    static let takeOff = 19.75
}

/// The off-beats from `from` until the select, but not in the hush.
func bandOffBeats(from: Double, every: Double = Score.beat) -> [Double] {
    stride(from: from + every / 2, to: BandCue.select, by: every).filter {
        !(Music.breakdown..<Music.drop).contains($0)
    }
}

#if PICTURE

// MARK: - Places

/// Ginger's place on the Dock, between the gong and the piano.
let bandGingerX = 46.0
/// Where the drag ends, in screen points: the Trash in desktop.webp.
let bandTrash = CGPoint(x: 265, y: ground + 40)
/// The middle of the pile, which the drag moves and shrinks it about.
let bandPileMiddle = CGPoint(x: 140, y: ground - 40)

/// Frame 0's camera and the end's: close on ginger.
let bandClose = Camera(x: bandGingerX + 64, zoom: 2.0, feet: 1480, below: 20)
/// The whole pile, from the gong to the violin.
let bandWide = Camera(x: 150, zoom: 1.58, feet: 1260, below: 100)
/// The pile and the Trash, for the drag.
let bandDrag = Camera(x: 190, zoom: 1.58, feet: 1260, below: 100)

// MARK: - The pile

/// One instrument in the pile: where it rests, when it lands, and when it bounces with its part.
struct BandProp {
    let sprite: String
    /// Its left edge, and how far above the Dock its bottom edge rests, in points.
    let x: Double
    let rest: Double
    let lands: Double
    /// Degrees it leans, about the middle of its bottom edge. Negative leans left.
    var lean = 0.0
    /// When it bounces with its part. From the drop until the select, everything bounces on the beat too.
    var hits: [Double] = []
    /// How long it falls for, from above the frame.
    var fall = 0.3
}

/// The pile, back to front.
let bandProps: [BandProp] = [
    BandProp(sprite: "band-gong", x: 0, rest: 0, lands: BandCue.gong, hits: [BandCue.swat]),
    BandProp(
        sprite: "band-drum", x: 4, rest: 0, lands: BandCue.drum,
        hits: stride(from: BandCue.drum + 0.5, to: BandCue.select, by: 1).filter {
            !(Music.breakdown..<Music.drop).contains($0)
        }),
    BandProp(
        sprite: "band-violin", x: 16, rest: 36, lands: BandCue.violin, lean: 8,
        hits: stride(from: BandCue.violin + 2, to: Music.breakdown, by: 2).map { $0 }),
    BandProp(
        sprite: "band-double-bass", x: 204, rest: 0, lands: BandCue.doubleBass, lean: -4,
        hits: bandOffBeats(from: BandCue.doubleBass - 0.125, every: 0.25)),
    BandProp(
        sprite: "band-piano", x: 176, rest: 0, lands: BandCue.piano, hits: bandOffBeats(from: BandCue.piano - 0.25)),
    BandProp(
        sprite: "band-trumpet", x: 172, rest: 60, lands: BandCue.trumpet,
        hits: (4..<10).flatMap { Score.tune(bar: $0).map(\.at) }.filter { $0 < Music.breakdown }),
    BandProp(
        sprite: "band-cowbell", x: 196, rest: 88, lands: BandCue.cowbell, hits: bandOffBeats(from: BandCue.cowbell)),
    BandProp(
        sprite: "band-anvil", x: 80, rest: 0, lands: BandCue.drop, hits: [14.5, 15.5, 16.5, 17.5],
        fall: BandCue.drop - BandCue.anvilFalls),
]

/// The beats after the drop, when the whole pile bounces.
let bandPileBeats = Array(stride(from: BandCue.drop, to: BandCue.select, by: Score.beat))

/// How far the drag has taken the pile: 0 before the grab, 1 in the Trash.
func bandDragged(_ t: Double) -> Double { easeInOut(clamp01((t - BandCue.grab) / (BandCue.binned - BandCue.grab))) }

/// The drag's move and shrink, about the middle of the pile.
func bandDragTransform(_ t: Double) -> CGAffineTransform {
    let u = bandDragged(t)
    let to = CGPoint(
        x: lerp(bandPileMiddle.x, bandTrash.x, u), y: lerp(bandPileMiddle.y, bandTrash.y, u) - 60 * sin(.pi * u))
    let scale = lerp(1, 0.12, u * u)
    return CGAffineTransform(translationX: to.x, y: to.y).scaledBy(x: scale, y: scale)
        .translatedBy(x: -bandPileMiddle.x, y: -bandPileMiddle.y)
}

/// The selection box's corners: where the cursor presses, and where it is now.
let bandSelectFrom = CGPoint(x: -4, y: ground - 132)
let bandSelectTo = CGPoint(x: 290, y: ground + 6)

func bandSelectCorner(_ t: Double) -> CGPoint {
    lerp(bandSelectFrom, bandSelectTo, easeInOut(clamp01((t - BandCue.select) / (BandCue.selected - BandCue.select))))
}

/// A prop's rectangle as it rests, in points.
func bandRest(_ prop: BandProp) -> CGRect {
    let image = sprite(prop.sprite)
    let w = Double(image.width) * spritePixel
    let h = Double(image.height) * spritePixel
    return CGRect(x: prop.x, y: ground - prop.rest - h, width: w, height: h)
}

/// Whether the selection has a prop: once the box has reached its middle, until it goes in the Trash.
func bandSelected(_ prop: BandProp, t: Double) -> Bool {
    guard t >= BandCue.select && t < BandCue.binned else { return false }
    let middle = CGPoint(x: bandRest(prop).midX, y: bandRest(prop).midY)
    let corner = bandSelectCorner(t)
    return middle.x <= corner.x && middle.y <= corner.y
}

/// The instruments on the Dock. The pile is drawn behind the cats, but the anvil falls in front of them.
struct BandPile: Layer {
    let depth: Depth
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        guard t < BandCue.binned else { return }
        ctx.saveGState()
        ctx.concatenate(bandDragTransform(t))
        for prop in bandProps {
            let falling = t < prop.lands
            if falling != (depth == .front) { continue }
            drawBandProp(prop, t: t, ctx: ctx)
        }
        ctx.restoreGState()
    }
}

func drawBandProp(_ prop: BandProp, t: Double, ctx: CGContext) {
    guard t >= prop.lands - prop.fall else { return }
    let rest = bandRest(prop)
    let since = t - prop.lands
    let drop = since < 0 ? 520 * (1 - easeIn(clamp01(1 + since / prop.fall))) : 0
    var squashX = 1.0
    var squashY = 1.0
    if since >= 0 && since < 0.4 {
        let s = 0.22 * exp(-since * 10) * cos(since * 28)
        squashY -= s
        squashX += s * 0.6
    }
    var kick = 0.0
    for hit in prop.hits + bandPileBeats where t >= hit && t - hit < 0.3 { kick = max(kick, exp(-(t - hit) * 16)) }
    squashY *= 1 - 0.1 * kick
    squashX *= 1 + 0.06 * kick
    var lean = prop.lean
    if prop.sprite == "band-gong" && t >= BandCue.swat {
        let age = t - BandCue.swat
        lean += 5 * exp(-age * 2.5) * sin(age * 16)
    }

    ctx.saveGState()
    ctx.translateBy(x: rest.midX, y: rest.maxY - drop)
    if bandSelected(prop, t: t) {
        let highlight = CGRect(
            x: -rest.width / 2 - 4, y: -rest.height - 4, width: rest.width + 8, height: rest.height + 8)
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.28))
        ctx.addPath(CGPath(roundedRect: highlight, cornerWidth: 8, cornerHeight: 8, transform: nil))
        ctx.fillPath()
    }
    ctx.rotate(by: lean * .pi / 180)
    ctx.scaleBy(x: squashX, y: squashY)
    ctx.interpolationQuality = .none
    drawImage(
        sprite(prop.sprite), in: CGRect(x: -rest.width / 2, y: -rest.height, width: rest.width, height: rest.height),
        ctx: ctx)
    ctx.restoreGState()
}

/// A shadow on the Dock under each falling instrument, growing as it nears. The anvil's grows through the hush.
struct BandShadows: Layer {
    var depth: Depth { .desktop }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        for prop in bandProps where prop.rest == 0 {
            let start = prop.sprite == "band-anvil" ? BandCue.swat : prop.lands - prop.fall
            guard t >= start && t < prop.lands else { continue }
            let u = (t - start) / (prop.lands - start)
            let rest = bandRest(prop)
            let w = rest.width * lerp(0.3, 1, u)
            ctx.setFillColor(CGColor(gray: 0, alpha: 0.4 * u))
            ctx.fillEllipse(in: CGRect(x: rest.midX - w / 2, y: ground - 5, width: w, height: 10))
        }
    }
}

/// The macOS selection box, from the press to the cursor.
struct BandSelection: Layer {
    var depth: Depth { .clicks }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        guard t >= BandCue.select && t < BandCue.selected + 0.05 else { return }
        let corner = bandSelectCorner(t)
        let box = CGRect(
            x: bandSelectFrom.x, y: bandSelectFrom.y, width: corner.x - bandSelectFrom.x,
            height: corner.y - bandSelectFrom.y)
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.18))
        ctx.fill(box)
        ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.7))
        ctx.setLineWidth(1)
        ctx.stroke(box)
    }
}

// MARK: - The cat

/// Ginger's place and pose at `t`.
func bandCat(_ t: Double) -> (x: Double, pose: Pose) {
    let cue = BandCue.self
    let x = bandGingerX
    // Frame 0's leap, from the end into the start.
    let leapTime = t < cue.landing ? t + duration : t
    if leapTime >= cue.takeOff {
        let u = (leapTime - cue.takeOff) / (duration + cue.landing - cue.takeOff)
        return (x, Pose(animation: "leap", lift: arc(u, height: 14)))
    }
    if t < cue.landing + 0.1 { return (x, Pose(animation: "crouch")) }
    if t < cue.drum {
        // Bopping to the chiptune, before he finds out.
        let beat = (t / Score.beat).rounded(.down) * Score.beat
        return (x, Pose(animation: "sit", eyes: .named("happy"), lift: hop(t - beat, height: 2)))
    }
    if t < cue.zoomies { return (x, Pose(animation: "sit", eyes: .named("hunting"))) }
    // Zoomies, and back before the double bass lands.
    if t < cue.turn {
        let u = easeInOut((t - cue.zoomies) / (cue.turn - cue.zoomies))
        return (lerp(x, 100, u), Pose(animation: "walk", frame: Int(t / 0.06) % 4))
    }
    if t < cue.turn + 0.1 { return (100, Pose(animation: "sit", flipped: true, eyes: .named("happy"))) }
    if t < cue.home {
        let u = easeInOut((t - cue.turn - 0.1) / (cue.home - cue.turn - 0.1))
        return (lerp(100, x, u), Pose(animation: "walk", frame: Int(t / 0.06) % 4, flipped: true))
    }

    if t < cue.windUp {
        // Bopping on the beat, turning to each instrument as it lands. The cowbell gets a wide-eyed stare.
        var eyes = Eyes.named("happy")
        for prop in bandProps where t >= prop.lands && t < prop.lands + 0.6 {
            eyes = prop.sprite == "band-cowbell" ? .named("hunting") : .gaze(prop.x > x ? 1 : -1, 0)
        }
        if t >= cue.cowbell && t < cue.cowbell + 1.2 { eyes = .named("hunting") }
        let beat = (t / Score.beat).rounded(.down) * Score.beat
        return (x, Pose(animation: "sit", eyes: eyes, lift: hop(t - beat, height: 2)))
    }
    let swatStart = cue.swat - swatHitsAfter
    if t < swatStart { return (x, Pose(animation: "crouch", frame: Int(t / 0.125) % 2)) }
    if let frame = clipFrame(swatClip.0, swatClip.1, t - swatStart) {
        return (x, Pose(animation: "swat-left", frame: frame))
    }
    if t < cue.jump {
        return (x, Pose(animation: "sit", eyes: t >= cue.lookUp ? .gaze(0, -1) : .named("happy")))
    }
    // Out of the way of the anvil, and down onto it.
    if t < cue.onAnvil {
        let u = (t - cue.jump) / (cue.onAnvil - cue.jump)
        return (x, Pose(animation: "leap", lift: (lerp(0, 10, u) + 22 * sin(.pi * u)).rounded()))
    }
    if t < cue.grab {
        let beat = (t / Score.beat).rounded(.down) * Score.beat
        let look: Eyes = t >= cue.cursorIn + 0.3 ? eyes(lookingAt: bandCursor(t), catX: x) : .named("happy")
        return (x, Pose(animation: "sit", eyes: look, lift: 10 + hop(t - beat, height: 2)))
    }
    // The anvil goes from under him.
    if t < cue.plop {
        return (x, Pose(animation: "fall", lift: (10 * (1 - easeIn((t - cue.grab) / (cue.plop - cue.grab)))).rounded()))
    }
    if t < cue.plop + 0.15 { return (x, Pose(animation: "crouch")) }
    if t < cue.crouch { return (x, Pose(animation: "sit", eyes: .named("fed-up"))) }
    return (x, Pose(animation: "crouch", frame: Int(t / 0.125) % 2))
}

// MARK: - The cursor

/// The cursor: in from the right, the selection box, then the drag to the Trash.
func bandCursor(_ t: Double) -> CGPoint? {
    let cue = BandCue.self
    let grabPoint = CGPoint(x: 212, y: ground - 36)
    guard t >= cue.cursorIn && t < cue.binned + 0.5 else { return nil }
    if t < cue.select {
        return lerp(CGPoint(x: 340, y: ground - 220), bandSelectFrom, easeOut((t - cue.cursorIn) / 0.45))
    }
    if t < cue.selected + 0.05 { return bandSelectCorner(t) }
    if t < cue.grab { return lerp(bandSelectTo, grabPoint, easeInOut((t - cue.selected - 0.05) / 0.1)) }
    if t < cue.binned { return grabPoint.applying(bandDragTransform(t)) }
    return lerp(bandTrash, CGPoint(x: 360, y: ground - 120), easeIn((t - cue.binned) / 0.5))
}

// MARK: - The scene

/// The camera: close on the leap, out to the pile, across to the Trash for the drag, and back in for the loop.
func bandCamera(_ t: Double) -> Camera {
    let cue = BandCue.self
    func mix(_ a: Camera, _ b: Camera, _ u: Double) -> Camera {
        let u = easeInOut(clamp01(u))
        return Camera(
            x: lerp(a.x, b.x, u), zoom: lerp(a.zoom, b.zoom, u), feet: lerp(a.feet, b.feet, u),
            below: lerp(a.below, b.below, u))
    }
    var camera =
        t < cue.select
        ? mix(bandClose, bandWide, (t - cue.drum) / 1.2)
        : t < cue.binned
            ? mix(bandWide, bandDrag, (t - cue.select) / 1.0) : mix(bandDrag, bandClose, (t - cue.binned) / 0.75)
    let landings = bandProps.map(\.lands) + [cue.landing, cue.onAnvil, cue.binned]
    camera.zoom *= 1 + landings.map { punch(t, $0, $0 == cue.drop ? 0.08 : 0.025) }.reduce(0, +)
    return camera
}

/// The Game Boy screen: all of the first bar, then a ring of colour bursting out of the drum as it lands, and
/// closing into the Trash at the end.
func bandGameBoy(_ t: Double, shot: Shot) -> GameBoy? {
    let cue = BandCue.self
    if t < cue.drum { return GameBoy() }
    if t < cue.drum + 0.6 {
        let drum = onScreen(CGPoint(x: 32, y: ground - 18), shot: shot, t: t, screen: screen)
        return GameBoy(centre: drum, clear: lerp(40, 2300, easeIn((t - cue.drum) / 0.6)))
    }
    guard t >= cue.grab else { return nil }
    // The colour closes in behind the pile as it goes, and onto the Trash as it lands.
    let u = clamp01((t - cue.grab) / (cue.binned - cue.grab))
    let clear = u < 0.85 ? 280 + 2020 * pow(1 - u / 0.85, 2) : 280 * (1 - (u - 0.85) / 0.15)
    return GameBoy(centre: onScreen(bandTrash, shot: shot, t: t, screen: screen), clear: clear)
}

func bandScene(_ t: Double) -> Shot {
    let cue = BandCue.self
    var shot = Shot()
    (shot.catX, shot.pose) = bandCat(t)
    shot.camera = bandCamera(t)
    shot.cursor = bandCursor(t)
    clicks([cue.select, cue.grab], at: shot.cursor ?? .zero, t, into: &shot)
    if t >= cue.select && t < cue.selected + 0.05 { shot.cursorPress = 1 }
    if t >= cue.grab && t < cue.binned { shot.cursorPress = 1 }

    shot.shake =
        shake(t, cue.drop, 26) + shake(t, cue.binned, 12)
        + cue.landings.map { shake(t, $0, 6) }.reduce(0, +)
    shot.flash = [(cue.drum, 0.35), (cue.drop, 0.55)].map { t >= $0.0 ? $0.1 * exp(-(t - $0.0) * 10) : 0 }.reduce(0, +)

    shot.add(BandShadows())
    shot.add(BandPile(depth: .cats))
    shot.add(BandPile(depth: .front))
    shot.add(BandSelection())
    if t > cue.zoomies && t < cue.turn { shot.add(SpeedLines()) }
    for prop in bandProps where t >= prop.lands && t < prop.lands + 0.5 {
        let rest = bandRest(prop)
        let feet = CGPoint(x: rest.minX, y: ground - prop.rest)
        shot.add(Dust(at: feet, age: t - prop.lands, seed: Int(prop.lands * 10)))
        shot.add(Dust(at: CGPoint(x: rest.maxX, y: feet.y), age: t - prop.lands, seed: Int(prop.lands * 10) + 1))
    }
    for (at, x) in [(cue.landing, shot.catX + 40), (cue.plop, shot.catX + 40), (cue.plop, shot.catX + 100)]
    where t >= at && t < at + 0.5 {
        shot.add(Dust(at: CGPoint(x: x, y: ground), age: t - at, seed: Int(at * 7 + x)))
    }
    if t >= cue.drop {
        for (i, x) in [100.0, 136, 60, 190].enumerated() {
            shot.add(Confetti(at: CGPoint(x: x, y: ground - 40), age: t - cue.drop - Double(i) * 0.05, seed: 40 + i))
        }
    }
    if t >= cue.binned && t < cue.binned + 0.5 {
        shot.add(Dust(at: CGPoint(x: bandTrash.x - 20, y: ground + 14), age: t - cue.binned, seed: 90))
        shot.add(Dust(at: CGPoint(x: bandTrash.x + 20, y: ground + 14), age: t - cue.binned, seed: 91))
    }

    shot.look = Look(grade: .day, bloom: 0.15, grain: 0.03, gameBoy: bandGameBoy(t, shot: shot))
    return shot
}

// MARK: - Captions

let bandCaptionLines: [(Double, String)] = [
    (0, "~me when i find out\nreal instrument\nsamples are\n*FOR FREE*"),
    (BandCue.drop, "i used *all*\nof them"),
    (BandCue.select, "they're *5 GB*"),
    // Nothing, so the last caption squashes out before the loop's.
    (duration - 0.25, ""),
]

let bandPixelCaptions = PixelCaptions(
    bandCaptionLines,
    hits: BandCue.landings.map { ($0, false) } + [
        (BandCue.drop, true), (BandCue.binned, true),
    ],
    impacts: [BandCue.drop])

#endif

#if SOUND

// MARK: - Music

enum BandExtras {
    static let cowbell = Instrument(file: "Percussion/Cowbell1_Hit_v2_rr1_Sum.wav")
    static let gong = Instrument(file: "Percussion/gongHit_f.wav")
    static let anvil = Instrument(file: "Percussion/Anvil_Hit1_v2_Sum.wav")
}

/// The chiptune theme, with the band taking over a part as each instrument lands, then crushed back into chiptune
/// as it goes in the Trash. The band plays only the instruments on screen. Each chiptune part but the tune stops half a
/// beat before its swap, and each new instrument plays 3 dB up for its first bar, so the swaps can be heard.
func bandSoundtrack(_ parts: Set<Part>) -> Track {
    let cue = BandCue.self
    let lineup = BandLineup(
        drums: cue.drum, bass: cue.doubleBass, chords: cue.piano, tune: cue.trumpet, arpeggio: Band.piano,
        arpeggioGain: 0.28, trumpet: cue.trumpet, piano: nil, pad: cue.violin, flourishes: false)
    let takeovers: [Part: Double] = [
        .drums: cue.drum, .transitions: cue.drum, .bass: cue.doubleBass, .chords: cue.piano, .melody: cue.trumpet,
    ]
    let band = Track(seconds: duration)
    for part in parts {
        let played = bandTheme([part], lineup: lineup)
        let start = takeovers[part]!
        for i in 0..<min(band.samples.count, played.samples.count) {
            let t = Double(i) / sampleRate
            let boost = part == .transitions ? 1 : 1 + 0.41 * clamp01((start + 2 - t) / 0.5) * (t >= start ? 1 : 0)
            band.samples[i] += played.samples[i] * Float(boost)
        }
    }
    // Before the drum there is only the reverb's tail from the loop's end, which the crunch silences anyway.
    for i in 0..<Int(cue.drum * sampleRate) { band.samples[i] = 0 }

    let extras = Track(seconds: duration + 3)
    if parts.contains(.drums) {
        for at in bandOffBeats(from: cue.cowbell) {
            BandExtras.cowbell.play(0, at: at, length: 0.25, gain: 0.45, release: 0.05, into: extras)
        }
        BandExtras.anvil.play(0, at: cue.drop, length: 1.2, gain: 0.7, into: extras)
        for at in stride(from: cue.onAnvil, to: cue.grab, by: 1) {
            BandExtras.anvil.play(0, at: at, length: 0.4, gain: 0.3, release: 0.2, into: extras)
        }
    }
    if parts.contains(.transitions) {
        BandExtras.gong.play(0, at: cue.swat, length: 1.2, gain: 1.0, release: 0.6, into: extras)
    }
    let room = reverb(extras, wet: 0.12, length: duration)
    for i in band.samples.indices { band.samples[i] += room.samples[i] }

    bitCrush(band, from: cue.grab, until: cue.binned)
    // The chiptune plays each part until the band takes it over, 2 dB down to match the band.
    let chipLevel: Float = 0.8
    for part in parts {
        let chip = music([part])
        let gap = part == .melody || part == .transitions ? 0 : Score.beat / 2
        let end = Int((takeovers[part]! - gap) * sampleRate)
        let fade = 0.01 * sampleRate
        for i in 0..<end { band.samples[i] += chipLevel * chip.samples[i] * Float(min(1, Double(end - i) / fade)) }
    }
    // The chiptune theme's last bar climbs into frame 0.
    let chip = music(parts)
    let from = Int(cue.binned * sampleRate)
    for i in from..<min(band.samples.count, chip.samples.count) {
        band.samples[i] = chipLevel * chip.samples[i] * Float(min(1, Double(i - from) / (0.005 * sampleRate)))
    }
    return band
}

/// Crushes a track from `from` until `until`, as if saved at a falling sample rate, 48 kHz down to 4 kHz, in fewer
/// and fewer bits, 16 down to 4. Silent after `until`.
func bitCrush(_ track: Track, from: Double, until: Double) {
    let start = Int(from * sampleRate)
    let end = Int(until * sampleRate)
    var held: Float = 0
    for i in start..<track.samples.count {
        guard i < end else {
            track.samples[i] = 0
            continue
        }
        let u = Double(i - start) / Double(end - start)
        if (i - start) % Int(lerp(1, 12, u * u)) == 0 { held = track.samples[i] }
        let levels = pow(2, lerp(15, 3, u))
        track.samples[i] = Float((Double(held) * levels).rounded() / levels * (1 - 0.3 * u))
    }
}

// MARK: - Sound effects

extension Effects {
    /// A cartoon whistle falling in pitch, as the anvil comes down.
    func fallingWhistle(from: Double, until: Double) {
        let length = until - from
        var phase = 0.0
        track.add(at: from, length: length, gain: 0.09) { u in
            let f = lerp(2400, 700, u / length) * (1 + 0.012 * sin(u * 2 * .pi * 7))
            phase += f / sampleRate
            return sin(2 * .pi * phase) * min(1, u * 20)
        }
    }

    /// The Trash crunching up what it was given: noise in sharp crackles.
    func trashCrunch(_ at: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: 0.5, gain: 0.7) { u in
            let crackle = Int(u * 120) * 37 % 11 > 4 ? 1.0 : 0.15
            return filter(noise.next(), cutoff: 3000) * crackle * exp(-u * 6)
        }
        thud(at, gain: 0.7)
    }

    func band() {
        let cue = BandCue.self
        thud(cue.landing, gain: 0.6)
        sparkle(cue.drum)
        zoomies(cue.zoomies)
        for at in cue.landings { thud(at, gain: 0.8) }
        swipe(cue.swat, gain: 0.6)
        fallingWhistle(from: cue.swat + 0.1, until: cue.drop - 0.05)
        thud(cue.drop, gain: 1.4)
        whoosh(cue.jump, length: 0.6, gain: 0.3)
        thud(cue.onAnvil, gain: 0.5)
        for at in [cue.select, cue.selected + 0.05, cue.grab] { click(at) }
        whoosh(cue.grab, length: cue.binned - cue.grab, gain: 0.3)
        thud(cue.plop, gain: 0.6)
        trashCrunch(cue.binned)
        for i in 0..<2 { tick(cue.crouch + Double(i) * 0.125, gain: 0.12) }
        whoosh(cue.takeOff, length: duration - cue.takeOff, gain: 0.3)
    }
}

#endif
