// The Christmas video, made 2026-12-11: the calico finds out the Christmas tree's baubles are in tune. She plays the
// Christmas special's tune on them, every bauble ringing its note, and swats the ones on her side on the downbeats
// and the held notes. On bar 5 the band fills out and the lights chase. On bar 8's wistful chord the lights dim and
// she looks up at the glowing star for 2 beats. In bar 10 she crouches and leaps for the tree, and the swat lands on
// frame 0, the first note of the loop. The captions narrate it like a Christmas TV special.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// The calico plays the Christmas tree's baubles.
struct ChristmasVideo: Video {
    let name = "christmas"
    var length: Double { ChristmasScore.end }
    #if PICTURE
    func scene(_ t: Double) -> Shot { christmasScene(t) }
    var captions: [(Double, String)] { christmasCaptionLines }
    var pixelCaptions: PixelCaptions? { christmasPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) {}
    func musicParts(_ parts: Set<Part>) -> Track { christmasTheme(parts) }
    var barLines: [Double] { ChristmasScore.barLines }
    #endif
}

/// Every moment the picture and the sound share.
enum ChristmasCue {
    /// Bar 3: the second caption.
    static let glock = ChristmasScore.at(bar: 2, step: 0)
    /// Bar 5: the bell tree, the harp run and the full band. The lights chase from here.
    static let full = ChristmasScore.at(bar: 4, step: 0)
    /// Bar 6: A7, the III7 that leads into bar 7's Dm7.
    static let secondary = ChristmasScore.at(bar: 5, step: 0)
    /// Bar 8, the drop. Its wistful chord, the minor iv Bbm6, comes on beat 3 and lasts until bar 9.
    static let drop = ChristmasScore.at(bar: 7, step: 0)
    static let wistful = ChristmasScore.at(bar: 7, step: 4)
    static let wistfulEnds = ChristmasScore.at(bar: 8, step: 0)
    /// Bar 10: she crouches, then leaps for the tree, and the swat lands on frame 0.
    static let crouch = ChristmasScore.at(bar: 9, step: 0)
    static let leap = ChristmasScore.end - 1.1
    static let end = ChristmasScore.end
}

#if PICTURE

// MARK: - The tree

/// The calico's place, and the middle of the tree beside her, within reach of her right paw.
let christmasCatX = 150.0
let christmasTreeX = christmasCatX + 186
/// The tree sprite's size in sprite pixels, and the rows its pot takes, as stages/christmas.py draws it.
let christmasTreeHeight = 46
let christmasPot = 5

/// How far the needles reach either side of the tree's middle on a sprite row, counted from the top.
func christmasHalfWidth(_ row: Int) -> Int {
    let tier = min(row / 14, 2)
    return Int(1 + Double(tier) * 3.5 + Double(row - tier * 14) * 0.75)
}

/// One bauble: the note it rings, where its middle hangs, and its colour.
struct Bauble {
    let note: Int
    let colour: String
    /// Its middle, in points.
    let middle: CGPoint
    /// Whether it hangs on her side of the tree, so she can reach it.
    let near: Bool
}

/// A bauble for every pitch in the tune, higher for a higher note. The notes she swats hang on her side.
let christmasBaubles: [Bauble] = {
    let near: Set<Int> = [64, 67, 69, 72, 74]
    let colours = ["red", "gold", "blue", "purple", "silver"]
    return [64, 65, 67, 69, 70, 71, 72, 73, 74].enumerated().map { i, note in
        let height = 28 + Double(note - 64) * 7.2
        let row = christmasTreeHeight - Int(height / spritePixel)
        let reach = Double(christmasHalfWidth(row)) * spritePixel
        let x = near.contains(note) ? christmasTreeX - reach + 6 : christmasTreeX + reach - 6
        return Bauble(
            note: note, colour: colours[i % colours.count], middle: CGPoint(x: x, y: ground - height),
            near: near.contains(note))
    }
}()

func christmasBauble(_ note: Int) -> Bauble {
    christmasBaubles.first { $0.note == note } ?? christmasBaubles[0]
}

/// Every glockenspiel note, with the time it rings.
let christmasNotes: [(at: Double, note: Int)] = (0..<Score.form.count).flatMap { bar in
    ChristmasScore.tune(bar: bar).map { (ChristmasScore.at(bar: bar, step: $0.step), $0.note) }
}

/// The swats: beats 1 and 3 of bars 1 to 9 when the note hangs on her side. The first is frame 0's.
let christmasSwats: [(at: Double, note: Int)] = (0..<9).flatMap { bar in
    [0, 4].compactMap { step in
        guard let note = ChristmasScore.melody(bar: bar)[step], christmasBauble(note).near else { return nil }
        return (ChristmasScore.at(bar: bar, step: step), note)
    }
}

/// How far a bauble swings at `t`, in radians, from every time its note rings.
func christmasSwing(_ bauble: Bauble, _ t: Double) -> Double {
    var angle = 0.0
    for (at, note) in christmasNotes where note == bauble.note && t >= at && t - at < 1.5 {
        let since = t - at
        angle += 0.45 * exp(-since * 4) * sin(since * 14)
    }
    return angle
}

/// How bright a bauble's sparkle is at `t`, just after its note rings.
func christmasSparkle(_ bauble: Bauble, _ t: Double) -> Double {
    christmasNotes.filter { $0.note == bauble.note && t >= $0.at }.map { exp(-(t - $0.at) * 6) }.max() ?? 0
}

/// The tree, its lights, its star and its baubles, behind the calico.
struct ChristmasTree: Layer {
    var depth: Depth { .desktop }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let tree = sprite("christmas-tree")
        let w = Double(tree.width) * spritePixel
        let h = Double(tree.height) * spritePixel
        ctx.interpolationQuality = .none
        drawImage(tree, in: CGRect(x: christmasTreeX - w / 2, y: ground - h, width: w, height: h), ctx: ctx)
        drawLights(t: t, top: ground - h, ctx: ctx)
        drawStar(t: t, top: ground - h, ctx: ctx)
        for bauble in christmasBaubles { drawBauble(bauble, t: t, ctx: ctx) }
    }

    /// A string of lights across each tier. They twinkle, then chase on the beat from bar 5.
    func drawLights(t: Double, top: Double, ctx: CGContext) {
        let colours = [
            CGColor(srgbRed: 1, green: 0.3, blue: 0.3, alpha: 1), CGColor(srgbRed: 1, green: 0.85, blue: 0.3, alpha: 1),
            CGColor(srgbRed: 0.4, green: 0.7, blue: 1, alpha: 1), CGColor(srgbRed: 0.5, green: 1, blue: 0.5, alpha: 1),
        ]
        let chasing = t >= ChristmasCue.full
        let beat = Int(((t - ChristmasCue.full) / Score.beat).rounded(.down))
        var index = 0
        for row in [10, 23, 36] {
            let half = christmasHalfWidth(row) - 1
            for column in stride(from: -half, through: half, by: 3) {
                // The string droops between the tree's edges.
                let droop = Double(half * half - column * column) / Double(max(1, half * half)) * 2
                let x = christmasTreeX + Double(column) * spritePixel
                let y = top + (Double(row) + droop) * spritePixel
                // On the wistful chord they all dim, so the star stands out.
                let wistful = t >= ChristmasCue.wistful && t < ChristmasCue.wistfulEnds
                let pattern =
                    chasing
                    ? ((index + beat) % 3 == 0 ? 1 : 0.35)
                    : 0.55 + 0.45 * sin(t * 3 + Double(index) * 1.7)
                let glow = wistful ? 0.2 : pattern
                let colour = colours[index % colours.count]
                ctx.setFillColor(colour.copy(alpha: 0.35 * glow)!)
                ctx.fill(CGRect(x: x - 4, y: y - 4, width: 12, height: 12))
                ctx.setFillColor(colour.copy(alpha: 0.4 + 0.6 * glow)!)
                ctx.fill(CGRect(x: x, y: y, width: spritePixel, height: spritePixel))
                index += 1
            }
        }
    }

    /// The star on top, which flares on frame 0 and on bar 5, and glows softly while she looks up at it.
    func drawStar(t: Double, top: Double, ctx: CGContext) {
        let star = sprite("christmas-star")
        let cue = ChristmasCue.self
        let look = clamp01((t - cue.wistful) / (cue.wistfulEnds - cue.wistful))
        let soft = t >= cue.wistful && t < cue.wistfulEnds ? 0.6 * sin(.pi * look) : 0
        let flare = ([0, cue.full].map { t >= $0 ? exp(-(t - $0) * 5) : 0 } + [soft]).max() ?? 0
        let size = Double(star.width) * spritePixel * (1 + 0.35 * flare)
        let middle = CGPoint(x: christmasTreeX, y: top - 10)
        ctx.setFillColor(CGColor(srgbRed: 1, green: 0.9, blue: 0.5, alpha: 0.12 + 0.3 * flare))
        let glow = 24 + 30 * flare
        ctx.fillEllipse(in: CGRect(x: middle.x - glow / 2, y: middle.y - glow / 2, width: glow, height: glow))
        drawImage(
            star, in: CGRect(x: middle.x - size / 2, y: middle.y - size / 2, width: size, height: size), ctx: ctx)
    }

    /// A bauble hanging from its hook, swinging on its note, with a sparkle.
    func drawBauble(_ bauble: Bauble, t: Double, ctx: CGContext) {
        let image = sprite("christmas-bauble-\(bauble.colour)")
        let w = Double(image.width) * spritePixel
        let h = Double(image.height) * spritePixel
        let hook = CGPoint(x: bauble.middle.x, y: bauble.middle.y - h / 2)
        ctx.saveGState()
        ctx.translateBy(x: hook.x, y: hook.y)
        ctx.rotate(by: christmasSwing(bauble, t))
        drawImage(image, in: CGRect(x: -w / 2, y: 0, width: w, height: h), ctx: ctx)
        let sparkle = christmasSparkle(bauble, t)
        if sparkle > 0.05 {
            ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 0.85, alpha: sparkle))
            let r = 6 + 14 * (1 - sparkle)
            for (dx, dy) in [(1.0, 0.0), (-1, 0), (0, 1), (0, -1)] {
                ctx.fill(CGRect(x: dx * r - 2, y: h / 2 + dy * r - 2, width: 4, height: 4))
            }
        }
        ctx.restoreGState()
    }
}

/// Snow falling all the way through. Each flake falls a whole number of times a loop, so frame 0 follows the end.
struct ChristmasSnow: Layer {
    let depth: Depth

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let fall = 640.0
        let loop = ChristmasCue.end
        for i in 0..<40 {
            let seed = i * 2 + (depth == .front ? 1 : 0)
            let laps = 1 + Int(hash(seed * 7) * 3)
            let y = (hash(seed * 3) * fall + t / loop * fall * Double(laps)).truncatingRemainder(dividingBy: fall)
            let x = -40 + hash(seed * 5) * 560 + 8 * sin(2 * .pi * t / loop * Double(laps) + Double(seed))
            ctx.setFillColor(CGColor(gray: 1, alpha: depth == .front ? 0.9 : 0.6))
            ctx.fill(CGRect(x: x, y: ground - fall + y, width: spritePixel, height: spritePixel))
        }
    }
}

// MARK: - The cat

/// How high she hops to swat a bauble, in sprite pixels, and how far she leans in.
func christmasReach(_ note: Int) -> (lift: Double, lean: Double) {
    let bauble = christmasBauble(note)
    let lift = ((ground - bauble.middle.y - 28) / spritePixel).rounded()
    let lean = ((bauble.middle.x - (christmasCatX + 126)) / spritePixel).rounded()
    return (lift, lean)
}

/// The calico's pose at `t`.
func christmasCat(_ t: Double) -> Pose {
    let cue = ChristmasCue.self
    // The swat whose wind-up started last. Frame 0's swat winds up at the end of the loop.
    let swats = christmasSwats + [(at: cue.end, note: christmasSwats[0].note)]
    if let swat = swats.last(where: { t >= $0.at - swatHitsAfter }), t < swat.at + 0.35,
        let frame = clipFrame(swatClip.0, swatClip.1, t - swat.at + swatHitsAfter)
    {
        let reach = christmasReach(swat.note)
        let since = t - swat.at
        // Up during the wind-up, held from the leap at the end, and down after the hit.
        let up =
            since < 0
            ? (swat.at == cue.end ? 1 : easeOut(1 + since / swatHitsAfter))
            : max(0, 1 - since / 0.3)
        return Pose(
            animation: "swat-right", frame: frame, offsetX: Int(reach.lean * up),
            lift: (reach.lift * up).rounded())
    }
    // Frame 0's swat comes down.
    if t < 0.35 {
        let reach = christmasReach(christmasSwats[0].note)
        let up = max(0, 1 - t / 0.3)
        return Pose(animation: "sit", eyes: .named("hunting"), offsetX: Int(reach.lean * up), lift: reach.lift * up)
    }
    let bop = hop(t.truncatingRemainder(dividingBy: Score.beat), height: 2)
    // Bars 1 to 4: she bops between swats, watching the baubles ring.
    if t < cue.full {
        let ringing = christmasNotes.last { $0.at <= t }
        let up = ringing.map { christmasBauble($0.note).middle.y < ground - 60 } ?? false
        return Pose(animation: "sit", eyes: .gaze(1, up ? -1 : 0), lift: bop)
    }
    // Bar 8's wistful chord: she looks up at the star.
    if t >= cue.wistful && t < cue.wistfulEnds { return Pose(animation: "sit", eyes: .gaze(1, -1)) }
    // Bars 5 to 9: bopping with a heart between swats.
    if t < cue.crouch { return Pose(animation: "sit", eyes: .named("happy"), effects: ["heart"], lift: bop) }
    // Bar 10: a wiggle, then the leap.
    if t < cue.leap { return Pose(animation: "crouch", frame: Int(t / 0.125) % 2) }
    let reach = christmasReach(christmasSwats[0].note)
    let u = easeOut((t - cue.leap) / (cue.end - swatHitsAfter - cue.leap))
    return Pose(animation: "leap", offsetX: Int(reach.lean * u), lift: (reach.lift * u + arc(u, height: 6)).rounded())
}

// MARK: - The scene

let christmasCamera = Camera(x: 292, zoom: 1.5, feet: 1320, below: 40)

func christmasScene(_ t: Double) -> Shot {
    let cue = ChristmasCue.self
    var shot = Shot()
    shot.catX = christmasCatX
    shot.pose = christmasCat(t)
    var camera = christmasCamera
    camera.zoom *= 1 + punch(t, 0, 0.04) + punch(t, cue.full, 0.06)
    shot.camera = camera
    shot.shake = shake(t, 0, 8) + shake(t, cue.full, 14)
    shot.flash = t >= cue.full ? 0.45 * exp(-(t - cue.full) * 10) : 0
    shot.coat = .calico
    shot.night = t >= cue.wistful && t < cue.wistfulEnds ? 0.45 : 0.25

    shot.add(ChristmasSnow(depth: .desktop))
    shot.add(ChristmasTree())
    shot.add(ChristmasSnow(depth: .front))
    if t >= cue.full {
        for (i, x) in [260.0, 330, 400, 200].enumerated() {
            shot.add(Confetti(at: CGPoint(x: x, y: ground - 120), age: t - cue.full - Double(i) * 0.05, seed: 60 + i))
        }
    }
    shot.look = Look(grade: .dusk, bloom: 0.35, grain: 0.03)
    return shot
}

// MARK: - Captions

let christmasCaptionLines: [(Double, String)] = [
    (0, "merry *catmas*"),
    (ChristmasCue.glock, "the glockenspiel\nis doing the\n*heavy lifting*"),
    (ChristmasCue.full, "the F is an *F6*\n~(it's jazz now)"),
    (ChristmasCue.secondary, "then *III7* to vi\n~(the mariah carey move)"),
    // The minor iv is Bbm6, on beat 3 of bar 8. "White Christmas" uses the same move.
    (ChristmasCue.drop, "the *wistful* iv\n~(see: white christmas)"),
    // Bars 9 and 10 are Gm7 and C7, ii and V. The I is the F on frame 0, where the leap's swat lands.
    (ChristmasCue.crouch, "then a *ii-V-I*\nback to the tonic\n~(the happy one)"),
    // Nothing, so the last caption squashes out before the loop's.
    (ChristmasCue.end - 0.25, ""),
]

let christmasPixelCaptions = PixelCaptions(
    christmasCaptionLines,
    hits: christmasSwats.map { ($0.at, $0.at == ChristmasCue.full) },
    impacts: [ChristmasCue.full],
    pulseFrom: ChristmasCue.full)

#endif
