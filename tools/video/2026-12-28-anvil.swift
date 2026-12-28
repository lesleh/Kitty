// Anvil: "follow me or the cat gets it". The cursor is a pair of scissors, the hostage is under an anvil on a rope, and
// he is too daft to be threatened. He jumps on the rope, bats the scissors shut himself, rides the anvil down and has a
// wash on it. It ends rather than loops: the user chose that on 28 December 2026.

import Foundation

struct AnvilVideo: Video {
    let name = "anvil"
    var length: Double { AnvilCue.end }
    #if PICTURE
    var captions: [(Double, String)] { [] }
    var pixelCaptions: PixelCaptions? { anvilLines }
    func scene(_ t: Double) -> Shot { anvilScene(t) }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.anvil() }
    func soundtrack() -> Track { anvilScore() }
    #endif
}

/// The jump, the cut, the clang and the wash are on the beat of the theme that starts at the jump. The times in the
/// climb are seconds after the jump, as they are in stages/anvil.py.
enum AnvilCue {
    /// Two taunts, in thin air.
    static let taunts = [0.25, 1.0]
    /// The first cut, which gets halfway. Everything speeds up here, and again at `faster`.
    static let nick = 2.0
    static let faster = 3.6
    /// The second cut starts to close, and everything holds.
    static let hold = 4.88
    static let gasp = 5.85
    static let jump = 6.1

    static let wall = 0.5
    static let offWall = 0.66
    static let grab = 1.0
    /// His swats: 2 misses, then the 2 that knock the blades shut.
    static let swats = [2.5, 3.0, 3.75, 4.0]
    static let standOff = 3.18
    static let standOffEnds = 3.6
    /// Two snips in the air, during the stand-off.
    static let dares = [3.29, 3.48]

    static let halfCut = jump + 3.75
    static let cut = jump + 4
    static let clang = jump + 5
    /// He lands on the anvil just after it lands.
    static let landing = clang + 0.146
    /// The scissors turn back into an arrow.
    static let arrow = 11.7
    static let wash = jump + 6
    static let look = jump + 8
    static let end = 16.8
}

#if PICTURE
import CoreGraphics

let anvilLines = PixelCaptions(
    [
        (0, "follow me or *the cat gets it*"), (3, ""),
        (3.3, "this is your *last warning*"), (AnvilCue.gasp, ""),
        (6.7, "sir, you're *the hostage*"), (AnvilCue.jump + AnvilCue.standOff - 0.15, ""),
        (AnvilCue.wash, "well. *the cat got it*"),
        (AnvilCue.look, "so, follow me *please?*"),
    ],
    hits: [(AnvilCue.nick, true)], pulseFrom: .infinity,
    // Under him while he climbs, and clear of TikTok's buttons.
    places: [6.7: (top: 1140, shift: -76)])

// MARK: - The stage

/// The set is laid out in sprite pixels. This is the desktop point of a place on it: the rope is in the middle of the
/// frame at 60.5 across, and the Dock is 150 down.
func anvilPoint(_ x: Double, _ y: Double) -> CGPoint {
    CGPoint(x: x * spritePixel - 4, y: ground - (150 - y) * spritePixel)
}

private enum Stage {
    static let dock = 150.0
    /// The anvil's top when it hangs from a taut rope, before any sag.
    static let hung = 74.0
    /// How far it sags once he has cut halfway through, and how far it has to fall.
    static let slack = 9.0
    static let drop = 40.0
    static let gravity = 500.0
    /// When it lets go, to land on the clang.
    static let release = AnvilCue.clang - (2 * (drop - slack) / gravity).squareRoot()
    /// His place when he sits on the Dock, and on the anvil once it is down.
    static let floorSeat = 119.0
    static let anvilSeat = 88.0
    /// The rows where the rope is nicked by the first cut, and by the second, over his paws.
    static let firstNick = 62
    static let secondNick = 40
    /// How far down the rope is cut through.
    static let cutRow = 38
}

/// How far apart the scissors' blades are, in degrees each side.
private enum Blades {
    static let open = 27.0
    static let shut = 5.0
}

private func soft(_ v: Double) -> Double {
    let u = clamp01(v)
    return u * u * (3 - 2 * u)
}
private func keyed(_ t: Double, _ keys: [(Double, Double)]) -> Double { keyframes(t, keys, soft) }

/// The name of a clip's frame `since` seconds in, from stages/anvil.py. It holds on its last frame.
private func clip(_ name: String, _ since: Double, rate: Double = 30, last: Int) -> String {
    "anvil-\(name)-\(min(last, max(0, Int(since * rate + 1e-6))))"
}

/// Where everything on the set is, at one moment. Places are in the set's sprite pixels.
private struct AnvilPose {
    var cat = "anvil-stare"
    /// The half of him behind the rope, while he is on it.
    var far: String?
    var x = 44.0
    var y = Stage.floorSeat
    /// How far the anvil has dropped, how far the rope has swung at the bottom, and how far a hit knocks everything.
    var sag = 0.0
    var swing = 0.0
    var knock = (x: 0.0, y: 0.0)
    /// How far apart the blades are, or nil once they are an arrow.
    var blades: Double? = Blades.open
    var cursor = (x: 0.0, y: 0.0)
    /// The paw that shuts the blades goes in front of them.
    var pawWins = false
    /// A close-up on a place, or nil for the whole set.
    var lens: (x: Double, y: Double, zoom: Double)?
}

// MARK: - The peril

/// How far one snip drops the anvil, `since` seconds after it: a heavy lurch that settles 3 lower.
private func anvilNotch(_ since: Double) -> Double {
    guard since > 0 else { return 0 }
    return since < 0.07 ? 100 * since : 3 + 4 * exp(-(since - 0.07) * 9) * cos((since - 0.07) * 26)
}

private func anvilPeril(_ t: Double) -> AnvilPose {
    typealias Cue = AnvilCue
    var pose = AnvilPose()
    // They snip at him twice, cut halfway, back off, then come in for the second cut.
    let x = keyed(
        t,
        [
            (0, 74), (0.5, 73), (0.9, 70), (1.2, 70), (1.75, 58), (2.25, 58), (2.6, 68), (Cue.faster, 68),
            (Cue.hold, 58),
        ])
    let (open, shut) = (Blades.open, Blades.shut)
    pose.blades = keyed(
        t,
        [
            (0, open), (0.17, open), (0.25, shut), (0.31, shut), (0.45, open), (0.92, open), (1, shut), (1.06, shut),
            (1.2, open), (1.93, open), (2, shut), (2.25, shut), (2.42, open),
        ])
    pose.cursor = (x + 8.5, 62.5)
    guard t >= Cue.nick else {
        // He looks up at the anvil, and at the scissors while they snip.
        pose.cat = t > 0.28 && t < 1.45 ? "anvil-snips" : "anvil-up"
        return pose
    }
    let since = t - Cue.nick
    pose.sag = anvilNotch(since) + (t > Cue.faster ? 1 : 0) + (t > 4.24 ? 1 : 0) + (t > Cue.hold ? 1 : 0)
    pose.cat = t < Cue.faster ? "anvil-snips" : "anvil-stare"
    if since < 0.12 { pose.knock.x = Int(since * 24) % 2 == 0 ? -1 : 1 }
    guard t >= Cue.hold else {
        // The anvil swings wider and faster, as the camera creeps in.
        pose.swing = (1.6 + 0.5 * since) * sin(since * (4 + since))
        let creep = since / (Cue.hold - Cue.nick)
        pose.lens = (60, lerp(95, 86, creep), lerp(1, 1.25, creep))
        return pose
    }
    // Blades, eyes, blades, eyes.
    pose.blades = open - 9 * clamp01((t - Cue.hold) / (Cue.gasp - Cue.hold))
    if t < Cue.gasp { pose.cursor.x += Int(t * 24) % 2 == 0 ? 0 : 0.5 }
    switch t - Cue.hold {
    case ..<0.34: pose.lens = (65, 62, 2.9)
    case ..<0.62: pose.lens = (60, 132, 2.5)
    case ..<0.84: pose.lens = (65, 62, 3.6)
    case ..<(Cue.gasp - Cue.hold): pose.lens = (60, 132, 3)
    default:
        // Silence, and a wiggle.
        pose.cat = clip("windup", t - Cue.gasp, last: 7)
        pose.x = 40
    }
    return pose
}

// MARK: - The rope

/// The top of his sprite on the rope, `since` seconds after he grabs it: he drops, then pulls up 7 pixels twice.
private func anvilClimbTop(_ since: Double) -> Double {
    if since < 0.28 { return keyed(since, [(0, 32), (0.13, 41), (0.28, 38)]) }
    guard since < 1.23 else { return 24 }
    let pulls = min(1.9999, (since - 0.28) / 0.95 * 2)
    return 38 - 7 * (pulls.rounded(.down) + soft((pulls.truncatingRemainder(dividingBy: 1) - 0.45) / 0.55))
}

/// Roughly the middle of him, `u` seconds after the jump, for the camera to follow.
private func anvilCatMiddle(_ u: Double) -> CGPoint {
    typealias Cue = AnvilCue
    if u < Cue.wall {
        return thrown(CGPoint(x: 57, y: 132), CGPoint(x: 15, y: 87), u / Cue.wall, height: 8.5)
    }
    if u < Cue.offWall { return CGPoint(x: 15, y: 87) }
    if u < Cue.grab {
        let v = (u - Cue.offWall) / (Cue.grab - Cue.offWall)
        return thrown(CGPoint(x: 15, y: 87), CGPoint(x: 47, y: 62), v, height: 14)
    }
    return CGPoint(x: 53, y: anvilClimbTop(u - Cue.grab) + 26)
}

/// Where the camera looks and how close it is, for each shot on the rope. The stand-off has its own.
private func anvilRopeLens(_ u: Double) -> (x: Double, y: Double, zoom: Double) {
    typealias Cue = AnvilCue
    if u < 2.25 {
        // One move: it chases him to the edge, over to the rope and up it, a moment behind.
        var (x, y) = (0.0, 0.0)
        for k in 0..<12 {
            let place = anvilCatMiddle(max(0, u - 0.012 * Double(k)))
            x += place.x / 12
            y += place.y / 12
        }
        let punch = u >= Cue.wall ? 0.3 * exp(-(u - Cue.wall) * 7) : 0
        let zoom = keyed(u, [(0, 1.35), (0.4, 1.6), (0.7, 1.5), (1.2, 1.5), (2.25, 1.8)])
        return (x + 7 * soft((u - 1) / 0.4), y + 8, zoom + punch)
    }
    if u < 2.86 { return (66, 53, 1.8 + 0.12 * (u - 2.25)) }
    if u < Cue.standOffEnds { return (65, 52, 2 + 0.12 * (u - 2.86)) }
    return (65, 53, 1.9 + 0.3 * soft((u - Cue.standOffEnds) / 0.3))
}

/// The scissors on the rope: they back up from him, dodge 2 swats, dare him, come in for the cut, and leave.
private func anvilScissors(_ u: Double, into pose: inout AnvilPose) {
    typealias Cue = AnvilCue
    let (open, shut) = (Blades.open, Blades.shut)
    let x = keyed(
        u,
        [
            (0, 66), (2.94, 66), (3.02, 77), (3.08, 77), (3.2, 67), (3.57, 67), (3.71, 57.5), (3.8, 57.5),
            (3.88, 59.5), (3.97, 56), (4.12, 56), (4.3, 69),
        ])
    let y = keyed(u, [(1, 49), (1.25, 28), (2.45, 28), (2.52, 12), (2.68, 12), (2.88, 28)])
    let bob = u > 1.2 ? 0.8 * sin(u * 5) * (1 - soft((u - 3.6) / 0.4)) : 0
    pose.cursor = (x + 8.5, y + bob + 13.5)
    pose.blades = keyed(
        u,
        [
            (3.58, open), (3.7, open), (3.75, shut), (3.82, shut), (3.9, open), (3.98, open), (4, shut), (4.38, shut),
            (4.46, open),
        ])
    if u > 3.2 && u < 3.58 { pose.blades = 16 + 11 * cos((u - 3.2) / 0.38 * 4 * .pi) }
}

private func anvilOnRope(_ t: Double) -> AnvilPose {
    typealias Cue = AnvilCue
    let u = t - Cue.jump
    var pose = AnvilPose()
    pose.sag = 6
    pose.lens = anvilRopeLens(u)
    anvilScissors(u, into: &pose)
    if u < Cue.grab {
        pose.cat = clip("flight", (u * 30 + 1e-6).rounded(.down) / 30, rate: 60, last: 59)
        if u < Cue.wall {
            let at = thrown(CGPoint(x: 41, y: 116), CGPoint(x: -1, y: 71), u / Cue.wall, height: 8.5)
            (pose.x, pose.y) = (at.x, at.y)
        } else if u < Cue.offWall {
            let since = u - Cue.wall
            pose.cat = clip("flight", u, rate: 60, last: 59)
            (pose.x, pose.y) = (-1, 70)
            pose.knock.x = -0.8 * exp(-since * 25) * cos(since * 70)
        } else {
            let v = (u - Cue.offWall) / (Cue.grab - Cue.offWall)
            let at = thrown(CGPoint(x: -1, y: 70), CGPoint(x: 31, y: 44), v, height: 14)
            (pose.x, pose.y) = (at.x, at.y)
        }
        return pose
    }
    let since = u - Cue.grab
    // His pose changes 30 times a second, but 60 round a swat, which is quick.
    let quick = Cue.swats.contains { u - $0 > -0.07 && u - $0 < 0.05 }
    let clock = min(quick ? since : (since * 30 + 1e-6).rounded(.down) / 30, Cue.swats[3] - Cue.grab)
    pose.cat = clip("climb", clock, rate: 60, last: 188)
    pose.far = clip("climb-far", clock, rate: 60, last: 188)
    (pose.x, pose.y) = (32, anvilClimbTop(since))
    if t < Cue.cut {
        pose.swing = wobble(since, size: 3.6, decay: 1.7, speed: 8.5)
        for (swat, size) in zip(Cue.swats, [1.2, 1.6, 1.2]) {
            pose.swing += wobble(u - swat, size: size, decay: 4, speed: 13)
        }
    }
    pose.sag += wobble(since, size: 1.8, decay: 5, speed: 22)
    if t >= Cue.halfCut {
        let after = t - Cue.halfCut
        pose.sag += anvilNotch(after)
        pose.knock.x = 0.8 * exp(-after * 20) * cos(after * 90)
    }
    pose.pawWins = (t >= Cue.halfCut - 0.03 && t < Cue.halfCut + 0.05) || t >= Cue.cut - 0.03
    if t >= Cue.cut { pose.sag = Stage.slack }
    return pose
}

// MARK: - The fall, the wash and the look

private func anvilAfter(_ t: Double) -> AnvilPose {
    typealias Cue = AnvilCue
    var pose = AnvilPose()
    anvilScissors(t - Cue.jump, into: &pose)
    // Nothing falls for half a second: the anvil hangs in the air until it is looked at.
    let falling = max(0, t - Stage.release)
    let fallen = Stage.gravity / 2 * falling * falling
    pose.cat = clip("fall", t - Cue.cut, last: 35)
    pose.x = lerp(33, 44, clamp01(falling / 0.42))
    pose.y = min(Stage.anvilSeat, 26 + fallen)
    pose.sag = Stage.slack + min(fallen, Stage.drop - Stage.slack)
    guard t >= Cue.clang else { return pose }
    let since = t - Cue.clang
    pose.sag = Stage.drop + wobble(since, size: 2.5, decay: 11, speed: 34)
    if since < 0.4 { pose.knock.y = 3 * exp(-since * 9) * cos(since * 75) }
    if pose.y >= Stage.anvilSeat { pose.cat = since < 0.42 ? "anvil-low" : "anvil-stare" }
    if t >= Cue.arrow {
        pose.blades = nil
        // It waits, backs off for his wash, then creeps up to ask.
        let x = keyed(
            t,
            [
                (Cue.arrow + 0.12, 69), (Cue.wash, 88), (Cue.look + 0.15, 88), (Cue.look + 0.4, 84),
                (Cue.look + 0.55, 84), (Cue.look + 0.85, 79),
            ])
        let y = keyed(
            t,
            [
                (Cue.arrow + 0.12, 34), (Cue.wash, 100), (Cue.look + 0.15, 100), (Cue.look + 0.4, 101),
                (Cue.look + 0.55, 101), (Cue.look + 0.85, 102),
            ])
        pose.cursor = (x, y)
    }
    if t >= Cue.wash {
        pose.cat = t < Cue.look ? clip("wash", t - Cue.wash, last: 59) : clip("look", t - Cue.look, last: 82)
        pose.lens = (63, 104, 1.35)
    }
    return pose
}

private func anvilPose(_ t: Double) -> AnvilPose {
    if t < AnvilCue.jump { return anvilPeril(t) }
    // The camera stays close until the paw has landed.
    if t < AnvilCue.cut + 0.066 { return anvilOnRope(t) }
    if t < AnvilCue.cut + 0.1 {
        var pose = anvilOnRope(t)
        pose.lens = nil
        return pose
    }
    return anvilAfter(t)
}

// MARK: - Drawing

private let ropeColours: [Character: CGColor] = [
    "X": pixelPlum, "1": hexColour(0xDEBE84), "2": hexColour(0xA87E4E), "3": hexColour(0xF6E2B2),
]

/// Fills one sprite pixel of the set, or `size` of them square.
private func fillAnvil(_ x: Double, _ y: Double, _ colour: CGColor, wide: Double = 1, tall: Double = 1, ctx: CGContext)
{
    ctx.setFillColor(colour)
    ctx.fill(CGRect(origin: anvilPoint(x, y), size: CGSize(width: wide * spritePixel, height: tall * spritePixel)))
}

/// `count` rows of rope, 9 across with 2 spare each side, cut halfway through at each of `nicks`.
private func ropeRows(_ count: Int, nicks: [Int] = []) -> [[Character]] {
    var rows = (0..<count).map { y in
        Array("..") + (0..<5).map { i in i == 0 || i == 4 ? "X" : (i + y + 1) % 4 == 0 ? "2" : "1" } + Array("..")
    }
    let bite = ["..X11X3X.", "..X112XX.", "..X12X3..", "..X1X....", "..X1X....", "..X1X....", "..X21X.3."]
    for nick in nicks {
        for (i, row) in bite.dropFirst().enumerated() { rows[nick - 3 + i] = Array(row) }
        rows[nick + 3] = Array(bite[0])
    }
    return rows
}

/// Draws rope from `top` down, with each row pushed sideways by `bend` for its height.
private func drawRope(_ rows: [[Character]], top: Double, ctx: CGContext, bend: (Double) -> Double) {
    for (i, row) in rows.enumerated() {
        let y = top + Double(i)
        for (column, ch) in row.enumerated() {
            guard let colour = ropeColours[ch] else { continue }
            fillAnvil(56 + Double(column) + bend(y), y, colour, ctx: ctx)
        }
    }
}

/// Draws a sprite with its corner at a place on the set, leaning with the rope when it swings.
private func drawOnSet(_ name: String, _ x: Double, _ y: Double, swing: Double = 0, ctx: CGContext) {
    let at = anvilPoint(x, y)
    ctx.saveGState()
    if swing != 0 {
        let top = anvilPoint(0, 0).y
        ctx.concatenate(CGAffineTransform(a: 1, b: 0, c: swing / 80, d: 1, tx: -swing / 80 * top, ty: 0))
    }
    drawSprite(name, x: at.x, y: at.y, ctx: ctx)
    ctx.restoreGState()
}

/// Night, but for one chunky beam from above, in blocks the size of the cat's pixels. Each shade is one shape, so no
/// seams show between its rows.
private func drawAnvilBeam(ctx: CGContext) {
    let shades = [(1, 0.98, 0.86), (0.62, 0.64, 0.68), (0.27, 0.30, 0.42)]
    ctx.saveGState()
    ctx.setBlendMode(.multiply)
    // It is a little darker below the top of the Dock.
    for (rows, dim) in [(-8..<151, 1.0), (151..<216, 0.8)] {
        for (shade, (r, g, b)) in shades.enumerated() {
            for row in rows {
                let half = (17 + max(0, Double(row)) * 0.13).rounded()
                // How far from the middle this shade starts and ends.
                let (near, far) = [(0, half), (half, half + 5), (half + 5, 70)][shade]
                for left in [60 - far, 60 + near] {
                    ctx.addRect(
                        CGRect(
                            origin: anvilPoint(left, Double(row)),
                            size: CGSize(width: (far - near) * spritePixel, height: spritePixel)))
                }
            }
            ctx.setFillColor(CGColor(srgbRed: r * dim, green: g * dim, blue: b * dim, alpha: 1))
            ctx.fillPath()
        }
    }
    ctx.restoreGState()
}

/// Bits of rope thrown off by a snip.
private func drawStrands(_ since: Double, _ x: Double, _ y: Double, ctx: CGContext) {
    guard since >= 0 && since < 0.7 else { return }
    for k in 0..<7 {
        let speed = (x: Double(-34 + k * 12), y: Double(-46 + (k * 29) % 38))
        let colour = ropeColours[["1", "2", "3"][k % 3]]!
        fillAnvil(
            x + speed.x * since, y + speed.y * since + 150 * since * since, colour, wide: k % 2 == 1 ? 2 : 1, ctx: ctx)
    }
}

/// Chunky speed lines while he flies, and a burst where he hits the edge.
private func drawAnvilStreaks(_ u: Double, ctx: CGContext) {
    typealias Cue = AnvilCue
    if (u > 0.04 && u < 0.48) || (u > 0.7 && u < 0.98) {
        let way = u < Cue.wall ? 1.0 : -1
        for k in 0..<16 {
            let travel = Double(k * 53) + way * u * Double(240 + k * 9)
            let x = travel - (travel / 150).rounded(.down) * 150 - 15
            fillAnvil(x, Double((k * 37 + 11) % 118 + 14), pixelCream, wide: Double(6 + k * 5 % 9), ctx: ctx)
        }
    }
    let since = u - Cue.wall
    if since >= 0 && since < 0.14 {
        for k in 0..<7 {
            let angle = Double(-75 + 25 * k) * .pi / 180
            for step in 0..<6 {
                let far = 16 + since * 150 + Double(step)
                fillAnvil(-1 + far * cos(angle), 88 + far * sin(angle), pixelCream, ctx: ctx)
            }
        }
    }
}

/// Dust off the edge he bounces from, and both sides of the anvil's foot.
private func drawAnvilDust(_ t: Double, ctx: CGContext) {
    let bounced = t - AnvilCue.jump - AnvilCue.wall
    if bounced >= 0 && bounced < 0.4 {
        let n = 1 + bounced * 24
        for (x, y) in [(1.2, -2.4), (2.2, -1), (2.4, 0.8), (1.4, 2.2)] {
            fillAnvil(1 + n * x, 90 + n * y, pixelCream, wide: 2, tall: 2, ctx: ctx)
        }
    }
    let landed = t - AnvilCue.clang
    if landed >= 0 && landed < 0.6 {
        let n = 1 + landed * 24
        let blocks = [(3.4, 0.25, 6.0), (2.2, 0.9, 5), (1.2, 1.5, 5), (4.4, 0.6, 4), (2.8, 1.5, 3), (5.2, 0.2, 3)]
        for (x, y, size) in blocks {
            let block = max(1, (size - n / 2.6).rounded())
            for side in [-1.0, 1] {
                fillAnvil(
                    60 + side * (20 + n * x), Stage.dock - 2 - n * y + 0.03 * n * n, pixelCream, wide: block,
                    tall: block, ctx: ctx)
            }
        }
    }
}

/// The rope, whole or cut, and the anvil on it.
private func drawAnvilAndRope(_ pose: AnvilPose, _ t: Double, ctx: CGContext) {
    typealias Cue = AnvilCue
    let top = Stage.hung + pose.sag
    if t < Cue.cut {
        let nicks = t < Cue.nick ? [] : t < Cue.halfCut ? [Stage.firstNick] : [Stage.secondNick, Stage.firstNick]
        drawRope(ropeRows(75 + Int(pose.sag.rounded(.up)), nicks: nicks), top: 0, ctx: ctx) {
            pose.swing * clamp01($0 / 80)
        }
        drawOnSet("anvil-anvil", 32 + pose.swing, top, ctx: ctx)
        return
    }
    if t < Cue.wash {
        // The top end springs up out of the way, and whips.
        let since = t - Cue.cut
        let whip = 7 * exp(-since * 2.2) * sin(since * 13) + 1.5
        let gone = 11 * (1 - exp(-since * 22) * cos(since * 30))
        let end = Double(Stage.cutRow) - gone
        drawRope(ropeRows(Stage.cutRow) + [Array("..1X2.3..")], top: -gone, ctx: ctx) {
            whip * pow(clamp01(($0 + 12) / (end + 12)), 3)
        }
    }
    if t < Cue.clang {
        let stub = Double(Stage.cutRow) + 3 + max(0, pose.sag - Stage.slack)
        drawRope([Array("..3.1X2..")] + ropeRows(43, nicks: [20]), top: stub, ctx: ctx) { _ in 0 }
    }
    drawOnSet("anvil-anvil", 32, top, ctx: ctx)
    if t >= Cue.clang {
        drawOnSet(clip("loose", t - Cue.clang, rate: 60, last: 29), 52, top - 46, ctx: ctx)
    }
}

/// Everything on the set, back to front.
private func drawAnvilSet(_ pose: AnvilPose, _ t: Double, ctx: CGContext) {
    typealias Cue = AnvilCue
    ctx.saveGState()
    ctx.setShouldAntialias(false)
    if t >= Cue.jump && t < Cue.cut { drawAnvilStreaks(t - Cue.jump, ctx: ctx) }

    let onRope = pose.far != nil
    let lean = onRope ? pose.swing : 0
    func drawPointer() {
        ctx.saveGState()
        ctx.setShouldAntialias(true)
        let at = anvilPoint(pose.cursor.x, pose.cursor.y)
        if let blades = pose.blades {
            drawScissors(at: at, angle: blades, ctx: ctx)
        } else {
            let since = t - Cue.arrow
            drawCursor(at: at, press: 0, scale: 1.58 * (1 + 0.5 * exp(-since * 14) * cos(since * 30)), ctx: ctx)
        }
        ctx.restoreGState()
    }
    ctx.saveGState()
    ctx.translateBy(x: pose.knock.x * spritePixel, y: pose.knock.y * spritePixel)
    if let far = pose.far { drawOnSet(far, pose.x, pose.y, swing: lean, ctx: ctx) }
    drawAnvilAndRope(pose, t, ctx: ctx)
    if pose.pawWins { drawPointer() }
    drawOnSet(pose.cat, pose.x, pose.y, swing: lean, ctx: ctx)
    if onRope && Cue.swats.contains(where: { t - Cue.jump - $0 > -0.036 && t - Cue.jump - $0 < 0.02 }) {
        drawOnSet("anvil-smear", 32, pose.y, swing: lean, ctx: ctx)
    }
    ctx.restoreGState()

    drawStrands(t - Cue.nick, 61, 62, ctx: ctx)
    drawStrands(t - Cue.halfCut, 61, 40, ctx: ctx)
    drawStrands(t - Cue.cut, 61, 40, ctx: ctx)
    drawAnvilDust(t, ctx: ctx)
    if !pose.pawWins {
        ctx.translateBy(x: pose.knock.x * spritePixel, y: pose.knock.y * spritePixel)
        drawPointer()
    }
    ctx.restoreGState()
}

/// The camera on a place on the set. The place goes a little above the middle of the frame, as TikTok covers the bottom.
private func anvilCamera(_ lens: (x: Double, y: Double, zoom: Double)?) -> Camera {
    let wide = Camera(x: anvilPoint(60.5, 0).x, zoom: 1, feet: 1350, below: 170)
    guard let lens else { return wide }
    let scale = width / screen.width * lens.zoom
    let at = anvilPoint(lens.x, lens.y)
    // It never looks above the top of the wide shot, where the rope starts.
    let ceiling = wide.middleHeight - height / 2 / (width / screen.width)
    // Nor so far below the Dock that there is nothing to see.
    let middle = min(max(at.y + 150 / scale, ceiling + height / 2 / scale), 875 - 660 / scale)
    return Camera(x: at.x, zoom: lens.zoom, below: 170, middle: middle)
}

/// A western stand-off: the scissors over his eyes, in 2 strips, each creeping sideways.
private func drawStandOff(_ shot: Shot, _ u: Double, _ t: Double, ctx: CGContext) {
    let k = (u - AnvilCue.standOff) / (AnvilCue.standOffEnds - AnvilCue.standOff)
    ctx.setFillColor(CGColor(gray: 0, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let gap = 18.0
    // They share the part TikTok leaves clear, and the lower one runs on to the bottom, so his glare is not covered.
    let tall = (height - 320 - gap) / 2
    for (top, x, y, zoom) in [(0, 77 - k, 41.5, 4.6), (tall + gap, 52 + k, 45, 4)] {
        var strip = shot
        let at = anvilPoint(x, y)
        strip.camera = Camera(x: at.x, zoom: zoom, below: 170, middle: at.y)
        ctx.saveGState()
        ctx.clip(to: CGRect(x: 0, y: top, width: width, height: top == 0 ? tall : height - top))
        ctx.translateBy(x: 0, y: top + tall / 2 - height / 2)
        drawWorld(strip, t: t, desktop: desktop, screen: screen, ctx: ctx)
        ctx.restoreGState()
    }
}

func anvilScene(_ t: Double) -> Shot {
    typealias Cue = AnvilCue
    let pose = anvilPose(t)
    var shot = Shot()
    shot.catHidden = true
    shot.camera = anvilCamera(pose.lens)
    if t < Cue.jump { shot.draw(.desktop) { drawAnvilBeam(ctx: $0) } }
    let landed = t - Cue.clang
    if landed >= 0 && landed < 0.75 {
        // The Dock's icons jump, nearest first.
        shot.draw(.desktop) { ctx in
            for (icon, wait) in zip(ScreenshotIcon.all, [0.12, 0.08, 0.04, 0]) {
                icon.draw(lift: ScreenshotIcon.jolt(landed - wait), ctx: ctx)
            }
        }
        shot.flash = flash(t, Cue.clang, 0.85, decay: 16)
    }
    shot.draw(.front) { drawAnvilSet(pose, t, ctx: $0) }
    let u = t - Cue.jump
    if u >= Cue.standOff && u < Cue.standOffEnds {
        let world = shot
        shot.draw(.screen) { drawStandOff(world, u, t, ctx: $0) }
    }
    return shot
}
#endif

#if SOUND

// MARK: - The score

/// The dark bars: how long a beat is in each, and when each starts. The tune in them is the theme's, note for note.
private enum DarkBars {
    static let beats = [0.5, 0.4, 0.32]
    static let starts = [0, AnvilCue.nick, AnvilCue.faster]
}

extension Track {
    /// Two slightly detuned pulses through a low-pass: a growl that a phone can still play.
    fileprivate func growl(
        _ at: Double, _ note: Double, _ length: Double, _ gain: Double, cutoff: Double = 900, decay: Double = 3
    ) {
        let f = 440 * pow(2, (note - 69) / 12)
        var (a, b) = (LowPass(), LowPass())
        add(at: at, length: length, gain: gain) { u in
            b(a(pulse(u * f, freq: f) + pulse(u * f * 1.007, freq: f), cutoff: cutoff), cutoff: cutoff)
                * min(1, u * 300) * exp(-u * decay) * release(u, length * 0.9, length * 0.1)
        }
    }

    fileprivate func boom(_ at: Double, _ gain: Double) {
        add(at: at, length: 1.1, gain: 0.75 * gain, glide(from: 210, to: 48, over: 0.22) >>> { $0 * exp(-$1 * 4.5) })
        var noise = Noise(state: Seed.crash)
        var filter = LowPassChain(2)
        add(at: at, length: 0.5, gain: 0.3 * gain) { u in filter(noise.next(), cutoff: 1400) * exp(-u * 9) }
    }

    fileprivate func stab(_ at: Double, _ notes: [Int], _ gain: Double, length: Double) {
        for note in notes {
            growl(at, Double(note), length, gain / Double(notes.count) * 2, cutoff: 2200, decay: 6)
        }
    }

    /// A chord shivering, swelling from nothing.
    fileprivate func shiver(_ at: Double, _ notes: [Int], _ length: Double, _ gain: Double) {
        for note in notes {
            let f = midi(note)
            var filter = LowPass()
            add(at: at, length: length, gain: gain) { u in
                let w = u / length
                return filter(pulse(u * f, freq: f, duty: 0.25), cutoff: 1500 + 1500 * w)
                    * (0.55 + 0.45 * sin(2 * .pi * 10 * u)) * w * w
            }
        }
    }

    /// A snare roll that tightens and grows.
    fileprivate func roll(_ from: Double, _ to: Double, _ gain: Double) {
        var at = from
        while at < to - 0.02 {
            let w = (at - from) / (to - from)
            var noise = Noise(state: Seed.roll)
            var filter = LowPassChain(2)
            add(at: at, length: 0.09, gain: gain * (0.25 + 0.9 * w)) { u in
                filter(noise.next(), cutoff: 4200) * exp(-u * 32)
            }
            at += 0.12 - 0.065 * w
        }
    }

    /// A siren rising under noise.
    fileprivate func sweep(_ from: Double, _ length: Double, _ gain: Double) {
        var noise = Noise(state: Seed.riser)
        var filter = LowPassChain(2)
        var phase = 0.0
        add(at: from, length: length, gain: gain) { u in
            let w = u / length
            phase += 220 * pow(2, 2.6 * w) / sampleRate
            return (filter(noise.next(), cutoff: 300 + 6000 * w * w) + 0.3 * triangle(phase)) * w * w
        }
    }

    /// Adds `bar` of the theme at `at`, with a tiny fade each end.
    fileprivate func addBar(_ bar: Int, of theme: Track, at: Double) {
        let (from, to, count) = (Int(Double(bar) * 2 * sampleRate), Int(at * sampleRate), Int(2 * sampleRate))
        for i in 0..<count where to + i < samples.count {
            samples[to + i] += theme.samples[from + i] * Float(min(1, Double(min(i, count - 1 - i)) / 144))
        }
    }

    /// The tune in the dark bars, at each bar's own speed, an octave up in the last.
    fileprivate func addDarkTune() {
        for bar in 0..<3 {
            let (notes, beat) = (Score.melody[bar], DarkBars.beats[bar])
            for i in 0..<8 {
                guard let note = notes[i] else { continue }
                let next = (i + 1..<8).first { notes[$0] != nil } ?? 8
                let length = Double(next - i) * beat / 2 * [0.6, 0.9, 0.9][bar]
                let at = DarkBars.starts[bar] + Double(i) * beat / 2
                let f = midi(note + [0, 0, 12][bar])
                let bite = [0.05, 0.25, 0.3][bar]
                // Only the slow bar has room for an echo.
                for (delay, level) in bar == 0 ? [(0, 1), (beat * 0.75, 0.3)] : [(0, 1)] {
                    var phase = 0.0
                    var filter = LowPass()
                    add(at: at + delay, length: length, gain: [0.17, 0.19, 0.2][bar] * level) { u in
                        phase += f * delayedVibrato(u, depth: 0.011) / sampleRate
                        let edge = filter(
                            pulse(phase, freq: f, duty: 0.25) + pulse(phase / 2, freq: f / 2), cutoff: 2600)
                        return (steppedTriangle(phase) + bite * edge) * min(1, u / 0.004)
                            * release(u, length * 0.92, length * 0.08)
                    }
                }
            }
        }
    }

    /// A clock and 2 low notes a semitone apart, then a run that speeds up under stabs.
    fileprivate func addDarkBand() {
        boom(0, 0.6)
        for b in 0..<4 {
            let at = Double(b) * 0.5
            add(at: at, length: 0.04, gain: 0.16) { u in sin(2 * .pi * 2100 * u) * exp(-u * 130) }
            growl(at, b % 2 == 0 ? 50 : 51, 0.4, 0.16, cutoff: 800)
        }
        shiver(1, [57, 58], 1, 0.09)
        // The rope takes the weight.
        boom(AnvilCue.nick + 0.06, 1.1)
        let bass = [[52, 52, 53, 53], [53, 53, 55, 56]]
        let chords = [[64, 70, 74], [65, 71, 74]]
        for bar in 1...2 {
            let (beat, start, last) = (DarkBars.beats[bar], DarkBars.starts[bar], bar == 2)
            for s in 0..<16 {
                let note = bass[bar - 1][s / 4] + [0, 0, 12, 0, 0, 12, 0, 1][s % 8]
                growl(
                    start + Double(s) * beat / 4, Double(note), beat / 4, last ? 0.21 : 0.17,
                    cutoff: last ? 2000 : 1300, decay: 7)
            }
            for b in 0..<4 {
                let at = start + Double(b) * beat
                if last || b % 2 == 0 { boom(at, last ? 0.85 : 0.75) }
                if b % 2 == 1 { SynthDrum.clap(at, 1.5, self, cutoff: 3500, stages: 2) }
                if last || b == 0 || b == 3 { stab(at, chords[bar - 1].map { $0 + (last ? b : 0) }, 0.2, length: 0.25) }
            }
        }
    }

    /// One terrible chord, held and shaking, with everything rising under it.
    fileprivate func addDrama() {
        let (from, to) = (AnvilCue.hold, AnvilCue.gasp)
        boom(from, 1.3)
        stab(from, [57, 61, 65, 70], 0.4, length: 0.9)
        for note in [69, 73, 77, 82] {
            let f = midi(note)
            var filter = LowPass()
            add(at: from, length: to - from, gain: 0.075) { u in
                let w = u / (to - from)
                return filter(pulse(u * f, freq: f, duty: 0.25), cutoff: 1800 + 2500 * w)
                    * (0.6 + 0.4 * sin(2 * .pi * (12 * u + 7 * u * u))) * (0.6 + 0.8 * w)
            }
        }
        var (beat, gap) = (from + 0.24, 0.24)
        while beat < to - 0.03 {
            boom(beat, 0.5)
            beat += gap
            gap = max(0.09, gap * 0.8)
        }
        roll(from, to, 0.45)
        sweep(from - 0.6, to - from + 0.6, 0.34)
    }

    /// The last chord, on the theme's home note.
    fileprivate func addEnding(_ at: Double) {
        for (i, note) in [65, 69, 72, 77].enumerated() {
            let f = midi(note + 12)
            var filter = LowPass()
            add(at: at + Double(i) * 0.07, length: 1.7, gain: 0.07) { u in
                filter(pulse(u * f, freq: f, duty: 0.25), cutoff: 2200) * exp(-u * 3)
            }
        }
        add(at: at, length: 1.6, gain: 0.14) { u in
            steppedTriangle(u * midi(77)) * exp(-u * 2.4) * min(1, u * 300)
        }
        add(at: at, length: 0.9, gain: 0.26) { u in triangle(u * midi(53)) * min(1, u * 333) * exp(-u * 3.5) }
        SynthDrum.kick(at, 1, self)
    }
}

/// The theme gone dark and speeding up, a gasp of silence, then just the theme, because he is not worried. It stops for
/// the cut, and comes back for his wash.
func anvilScore() -> Track {
    typealias Cue = AnvilCue
    let score = Track(seconds: Cue.end)
    score.addDarkTune()
    score.addDarkBand()
    score.addDrama()
    // Each step of the danger is louder than the last, and the held chord is the loudest. Then nothing at all.
    for i in score.samples.indices {
        let t = Double(i) / sampleRate
        let level = t < Cue.nick ? 0.85 : t < Cue.faster ? 0.68 : t < Cue.hold ? 0.75 : t < Cue.gasp ? 1 : 0
        score.samples[i] *= Float(0.66 * level)
    }

    // For the stand-off the band drops out and only the tune is left.
    let (full, bare) = (Track(seconds: Cue.look), Track(seconds: Cue.look))
    for (theme, bars) in [(music(), full), (music([.melody]), bare)] {
        for bar in 0..<2 { bars.addBar(bar, of: theme, at: Cue.jump + Double(bar) * 2) }
    }
    let (from, to) = (Cue.jump + Cue.standOff, Cue.jump + Cue.standOffEnds)
    for i in Int(Cue.jump * sampleRate)..<Int(Cue.cut * sampleRate) {
        let t = Double(i) / sampleRate
        let alone = Float(clamp01(min((t - from) / 0.01, (to - t) / 0.01)))
        score.samples[i] += full.samples[i] * (1 - alone) + bare.samples[i] * alone
    }

    score.addBar(9, of: music(Set(Part.allCases).subtracting([.transitions])), at: Cue.wash)
    score.addEnding(Cue.look)
    return score
}

// MARK: - The sound effects

extension Effects {
    /// Two bright clicks, as the blades meet and lock.
    func snip(_ at: Double, gain: Double) {
        for (delay, f) in [(0, 3100.0), (0.055, 4300)] {
            var noise = Noise()
            track.add(at: at + delay, length: 0.09, gain: gain) { u in
                (sin(2 * .pi * f * u) * 0.5 + sin(2 * .pi * f * 1.47 * u) * 0.3 + noise.next() * 0.35) * exp(-u * 60)
            }
        }
    }

    /// A soft pat of a paw.
    func pawPat(_ at: Double, gain: Double) {
        var noise = Noise(state: Seed.clap)
        var filter = LowPass()
        track.add(at: at, length: 0.06, gain: gain) { u in filter(noise.next(), cutoff: 1800) * exp(-u * 75) }
        track.add(
            at: at, length: 0.07, gain: gain * 0.5, glide(from: 260, to: 130, over: 0.05) >>> { $0 * exp(-$1 * 45) })
    }

    /// A rubbery boing that slides from one pitch to another.
    func boing(_ at: Double, from: Double, to: Double, gain: Double) {
        var phase = 0.0
        track.add(at: at, length: 0.3, gain: gain) { u in
            phase += (from + (to - from) * min(1, u / 0.22)) * (1 + 0.09 * sin(2 * .pi * 22 * u)) / sampleRate
            return steppedTriangle(phase) * exp(-u * 9) * min(1, u * 300)
        }
    }

    /// An anvil landing: a struck bar of iron, on `note`, over a thump.
    func anvilClang(_ at: Double, note: Int) {
        let f = midi(note)
        for (ratio, gain, fade) in [(1, 0.34, 3), (2, 0.26, 3.4), (2.76, 0.2, 5), (4.07, 0.13, 7), (5.4, 0.1, 9)] {
            track.add(at: at, length: 1.6, gain: gain * 1.9) { u in
                sin(2 * .pi * f * ratio * u) * exp(-u * fade) * min(1, u * 2000)
            }
        }
        track.add(at: at, length: 0.35, gain: 1.3, glide(from: 190, to: 60, over: 0.12) >>> { $0 * exp(-$1 * 12) })
        var noise = Noise(state: Seed.crash)
        track.add(at: at, length: 0.12, gain: 0.45) { u in noise.next() * exp(-u * 45) }
    }

    func anvil() {
        typealias Cue = AnvilCue
        for (at, gain) in zip(Cue.taunts, [0.16, 0.2]) { snip(at, gain: gain) }
        snip(Cue.nick, gain: 0.5)

        // Everything he does makes a sound, under the theme.
        boing(Cue.jump, from: 260, to: 620, gain: 0.16)
        track.add(
            at: Cue.jump + Cue.wall, length: 0.16, gain: 0.5,
            glide(from: 230, to: 90, over: 0.07) >>> { $0 * exp(-$1 * 22) })
        boing(Cue.jump + Cue.wall + 0.02, from: 330, to: 880, gain: 0.2)
        strain(Cue.jump + Cue.grab, length: 0.45, gain: 0.5)
        for at in [1.41, 1.49, 1.89, 1.97] { pawPat(Cue.jump + at, gain: 0.22) }
        for at in Cue.swats.prefix(2) { swipe(Cue.jump + at, gain: 0.5) }
        for at in Cue.dares { snip(Cue.jump + at, gain: 0.24) }

        // One snip only ever gets halfway, so it takes 2.
        for at in [Cue.halfCut, Cue.cut] { pawPat(at - 0.02, gain: 0.7) }
        snip(Cue.halfCut, gain: 0.5)
        track.boom(Cue.halfCut + 0.06, 0.6)
        snip(Cue.cut, gain: 0.55)
        snip(Cue.cut + 0.4, gain: 0.1)
        // F, the theme's home note, then a very small tink as he lands.
        anvilClang(Cue.clang, note: 65)
        for (f, gain) in [(2093.0, 0.22), (5650, 0.08)] {
            track.add(at: Cue.landing, length: 0.4, gain: gain) { u in
                sin(2 * .pi * f * u) * exp(-u * 13) * min(1, u * 1500)
            }
        }
        track.add(
            at: Cue.arrow, length: 0.14, gain: 0.26, glide(from: 520, to: 1350, over: 0.07) >>> { $0 * exp(-$1 * 22) })
        for lick in 0..<3 { pawPat(Cue.wash + 0.17 + Double(lick) / 3, gain: 0.2) }
    }
}
#endif
