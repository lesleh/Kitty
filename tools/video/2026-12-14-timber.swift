// The timber video, made 2026-12-14: the Christmas video remade as a disaster film. Ginger, in a Santa hat, climbs
// the tree for the star while his sister, in antlers, plays the baubles below. He grabs the star, the tree tips on the
// drop and falls in slow motion, and every bauble rings a note as it lands. Then she swats the tree once, it springs
// back up with him on it, and the loop starts again. The real ginger knocked the real tree over 3 times that day.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Ginger climbs the tree, and it comes down.
struct TimberVideo: Video {
    let name = "timber"
    var length: Double { ChristmasScore.end }
    #if PICTURE
    func scene(_ t: Double) -> Shot { timberScene(t) }
    var captions: [(Double, String)] { timberCaptionLines }
    var pixelCaptions: PixelCaptions? { timberPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.timber() }
    func musicParts(_ parts: Set<Part>) -> Track {
        christmasTheme(parts, hush: TimberCue.hush..<TimberCue.drop, rings: timberMusicRings)
    }
    #endif
}

/// Every moment the picture and the sound share, in seconds.
enum TimberCue {
    /// Frame 0 to here is a flash-forward to the fall, in slow motion. Then the story starts.
    static let flash = 1.0
    /// Where the flash-forward picks the fall up, and how fast it plays it.
    static let flashFrom = 15.0
    static let flashSpeed = 0.4
    /// Ginger leaps into the tree and lands hard, and a bauble shakes loose and lands on the Dock.
    static let entry = 1.15
    static let looseLands = 1.45
    /// The cut to her close-up, on her first swat.
    static let closeOnHer = 1.5
    /// The pull back to the whole tree, with the first caption.
    static let pullBack = 2.0
    /// Ginger leaps up a perch on each.
    static let climbs = [3.0, 5.0]
    /// The push in on ginger's face as he eyes the star, with the second caption.
    static let pushIn = 6.0
    /// Bar 5: the full band, and the close-up of his paw and the star.
    static let reach = 8.0
    /// She stops playing and looks up.
    static let look = 10.0
    /// The whip pan up from her to him.
    static let whip = 11.0
    /// He gets the star.
    static let grab = 12.0
    /// The picture slows and the colour drains. From `hush`, only the glockenspiel plays.
    static let slow = 13.0
    static let hush = 13.5
    /// The drop: the tree tips past saving.
    static let drop = 14.0
    /// The wistful chord: ginger in mid-air with the star.
    static let hero = 15.0
    static let heroEnds = 15.75
    /// Bar 9: the tree hits the Dock.
    static let crash = 16.0
    /// Ginger lands on the fallen tree, and his hat lands on her.
    static let landed = 16.35
    static let hatLands = 16.6
    /// Bar 10: she swats the tree, and it springs back up with everything on it.
    static let reset = 18.0
    /// The tree starts to spring back up, just after her swat starts.
    static let springs = reset + 0.05
    static let upright = 18.9
    /// His hat flips back from her to him.
    static let hatBack = 19.0
    static let hatHome = 19.6
    static let end = ChristmasScore.end
}

/// When each bauble lands on the Dock, and the note it rings: the tones of bar 9's Gm7, falling twice.
let timberRings: [(at: Double, note: Int)] = [77, 74, 70, 67, 65, 77, 74, 70, 67, 65].enumerated().map { i, note in
    (TimberCue.crash + 0.09 * Double(i), note)
}

/// Every bauble note the music adds: the loose one landing in bar 1, on the F6's C, and the crash.
let timberMusicRings: [(at: Double, note: Int)] = [(at: TimberCue.looseLands, note: 72)] + timberRings

#if PICTURE

// MARK: - Places

/// The tree's middle and the calico's place, in screen points. The tree falls to the right, along the Dock.
let timberTreeX = 110.0
let timberCalicoX = 214.0
/// The left edge of ginger's frame while he is on the tree: a little left of its middle, so the star is up to his
/// right.
let timberGingerX = timberTreeX - 72
/// The tree sprite's size in sprite pixels, from stages/timber.py.
let timberTreeWidth = 64.0
let timberTreeHeight = 80.0
/// Ginger's perches, in sprite pixels above the ground: the middle of the tree, then 2 more as he climbs.
let timberPerches = [26.0, 33.0, 40.0]
/// Where he lands on the fallen tree.
let timberLanding = CGPoint(x: 166, y: ground - 22 * spritePixel - 64)

/// A point on the tree as it leans `angle` radians to the right about the bottom of its pot.
func onTree(_ p: CGPoint, angle: Double) -> CGPoint {
    let dx = p.x - timberTreeX
    let dy = p.y - ground
    return CGPoint(x: timberTreeX + dx * cos(angle) - dy * sin(angle), y: ground + dx * sin(angle) + dy * cos(angle))
}

// MARK: - Timing

/// How far through the fall things are, from 0 at the drop to 1 when they land: slow through the hero shot, then fast.
func timberFall(_ t: Double, lands: Double) -> Double {
    clamp01(remap(t, [(TimberCue.drop, 0), (TimberCue.hero, 0.3), (TimberCue.heroEnds, 0.45), (lands, 1)]))
}

/// The tree's gentle sway, which loops: a whole number of swings in the video.
func timberSway(_ t: Double) -> Double { 1.2 * sin(2 * .pi * t) }

/// How far the tree leans to the right, in radians: a little more with every climb and swat, then over on the drop,
/// flat on the Dock until she swats it, and a springy wobble back up.
func timberAngle(_ t: Double) -> Double {
    let cue = TimberCue.self
    let degrees: Double
    if t < cue.drop {
        let lean = keyframes(
            t, [(0, 2), (2.9, 2), (3.3, 4.5), (4.9, 4.5), (5.3, 7), (8, 9), (12, 13), (13, 17), (14, 24)])
        // Each landing on a perch sets it rocking.
        let landings = [(cue.entry, 7.0)] + cue.climbs.map { ($0 + 0.3, 3.0) }
        let kick = landings.map { at, size in wobble(t - at, size: size, decay: 3, speed: 9) }
        degrees = lean + timberSway(t) * (t < cue.slow ? 1 : 0.3) + kick.reduce(0, +)
    } else if t < cue.crash {
        degrees = 24 + 66 * pow(timberFall(t, lands: cue.crash), 1.6)
    } else if t < cue.springs {
        degrees = 90 - bounce(t - cue.crash, size: 5, decay: 9, speed: 16)
    } else {
        let since = t - cue.springs
        let target = 2 + timberSway(t)
        degrees = target + (90 - 2 - timberSway(cue.springs)) * exp(-since * 5) * cos(since * 10)
    }
    return degrees * .pi / 180
}

// MARK: - Faces

/// The pose with open eyes if it has none and its body sprite has none drawn in: the sit and fall frames leave the
/// eyes to a separate layer.
func timberWithEyes(_ pose: Pose) -> Pose {
    guard pose.eyes == nil, ["sit", "fall"].contains(pose.animation) else { return pose }
    var seen = pose
    seen.eyes = .gaze(0, 0)
    return seen
}

// MARK: - Heads

var timberHeadCache: [String: CGPoint] = [:]

/// The middle of the top of a cat sprite's head, in sprite pixels: the first row from the top whose widest run of
/// pixels spans the skull, below the ears.
func timberHead(_ name: String) -> CGPoint {
    if let head = timberHeadCache[name] { return head }
    let image = sprite(name)
    let w = image.width
    let h = image.height
    var pixels = [UInt8](repeating: 0, count: w * h * 4)
    pixels.withUnsafeMutableBytes { buffer in
        let context = CGContext(
            data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    }
    var head = CGPoint(x: Double(w) / 2, y: 5)
    rows: for y in 0..<h {
        var start = -1
        for x in 0...w {
            let solid = x < w && pixels[(y * w + x) * 4 + 3] > 0
            if solid && start < 0 { start = x }
            if !solid && start >= 0 {
                if x - start >= 12 {
                    head = CGPoint(x: Double(start + x) / 2, y: Double(y))
                    break rows
                }
                start = -1
            }
        }
    }
    timberHeadCache[name] = head
    return head
}

/// Something worn on the head: its sprite, and the point in it, in sprite pixels, that sits on the top of the head.
struct Headwear {
    let sprite: String
    let anchor: CGPoint
    static let hat = Headwear(sprite: "timber-hat", anchor: CGPoint(x: 9, y: 13))
    static let antlers = Headwear(sprite: "timber-antlers", anchor: CGPoint(x: 9, y: 8))
}

/// Where the top of the head is, in the coordinates the cat is drawn in.
func timberHeadPoint(coat: Coat, catX: Double, pose: Pose) -> CGPoint {
    let body = pose.sprite ?? "cat-\(coat.rawValue)-\(pose.animation)-\(pose.frame)"
    let head = timberHead(body)
    return CGPoint(
        x: catX + (Double(pose.offsetX) + head.x) * spritePixel,
        y: ground - (32 + pose.lift) * spritePixel + head.y * spritePixel)
}

/// Draws headwear with its anchor at `head`, turned by `spin` radians about it.
func drawHeadwear(_ wear: Headwear, at head: CGPoint, spin: Double = 0, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: head.x, y: head.y)
    ctx.rotate(by: spin)
    drawSprite(wear.sprite, x: -wear.anchor.x * spritePixel, y: -wear.anchor.y * spritePixel, ctx: ctx)
    ctx.restoreGState()
}

// MARK: - Ginger

/// Ginger's height on the tree while he climbs, in sprite pixels, with a hop on each leap.
func timberGingerLift(_ t: Double) -> Double {
    let cue = TimberCue.self
    if t < cue.entry {
        let u = clamp01((t - cue.flash + 0.15) / 0.3)
        return lerp(timberPerches[0] - 14, timberPerches[0], easeOut(u)) + arc(u, height: 6)
    }
    var lift = timberPerches[0]
    for (i, climb) in TimberCue.climbs.enumerated() where t >= climb - 0.05 {
        let u = clamp01((t - climb + 0.05) / 0.35)
        lift = lerp(timberPerches[i], timberPerches[i + 1], easeOut(u)) + arc(u, height: 5)
    }
    return t >= TimberCue.reset ? timberPerches[0] : lift
}

/// Ginger's pose while he is on the tree.
func timberGingerPose(_ t: Double) -> Pose {
    let cue = TimberCue.self
    if t < cue.entry { return Pose(animation: "fall", frame: 1, eyes: .gaze(0, -1)) }
    if t < cue.entry + 0.3 { return Pose(animation: "crouch", frame: 0) }
    for climb in cue.climbs {
        if t >= climb - 0.25 && t < climb - 0.05 { return Pose(animation: "crouch", frame: Int(t / 0.1) % 2) }
        if t >= climb - 0.05 && t < climb + 0.3 { return Pose(animation: "fall", frame: 1, eyes: .gaze(0, -1)) }
    }
    // Swats at the star on each beat of bars 5 and 6, and the one that gets it.
    let swats = [8.0, 9.0, 10.0, 11.0, cue.grab]
    if let swat = swats.last(where: { t >= $0 - swatHitsAfter }), t < swat + 0.35,
        let frame = clipFrame(swatClip.0, swatClip.1, t - swat + swatHitsAfter)
    {
        return Pose(animation: "swat-right", frame: frame)
    }
    if t >= cue.grab { return Pose(animation: "sit", eyes: .named("hunting"), mouth: "open") }
    if t >= cue.pushIn && t < cue.reach { return Pose(animation: "sit", eyes: .named("hunting")) }
    return Pose(animation: "sit", eyes: .gaze(1, -1))
}

/// Ginger's middle on the tree, in screen points, before the tree turns.
func timberGingerOnTree(_ t: Double) -> CGPoint {
    CGPoint(x: timberGingerX + 64, y: ground - timberGingerLift(t) * spritePixel - 64)
}

/// Where ginger's middle is in the world: on the tree, flying off it with the star, sitting in the wreckage, flung
/// back up, then on the tree again.
func timberGingerCentre(_ t: Double) -> CGPoint {
    let cue = TimberCue.self
    let onIt = { (t: Double) in onTree(timberGingerOnTree(t), angle: timberAngle(t)) }
    return Timeline(until: cue.drop, onIt)
        .fly(until: cue.landed, to: timberLanding, height: 70, pace: { timberFall($0, lands: cue.landed) })
        .hold(until: cue.springs)
        .fly(until: cue.upright, height: 90) { t in onTree(timberGingerOnTree(cue.upright), angle: timberAngle(t)) }
        .follow(onIt)
        .at(t)
}

/// Ginger's pose off the tree: falling with the star, sitting in the wreckage, then flung back up.
func timberGingerFlying(_ t: Double) -> Pose {
    let cue = TimberCue.self
    if t < cue.landed {
        return Pose(animation: "fall", frame: Int(t / 0.25) % 2, eyes: .named("hunting"), mouth: "open")
    }
    if t < cue.springs {
        return Pose(animation: "sit", eyes: .gaze(0, 0), effects: t >= cue.hatLands ? ["heart"] : [])
    }
    return Pose(animation: "fall", frame: 0, eyes: .named("hunting"))
}

/// Ginger's spin off the tree, in radians.
func timberGingerSpin(_ t: Double) -> Double {
    let cue = TimberCue.self
    if t >= cue.drop && t < cue.landed { return 0.5 * sin(.pi * timberFall(t, lands: cue.landed)) }
    if t >= cue.springs && t < cue.upright {
        return -2 * .pi * easeInOut((t - cue.springs) / (cue.upright - cue.springs))
    }
    return 0
}

/// Where the top of ginger's head is in the world.
func timberGingerHead(_ t: Double) -> CGPoint {
    let cue = TimberCue.self
    let onIt = t < cue.drop || t >= cue.upright
    let pose = onIt ? timberGingerPose(t) : timberGingerFlying(t)
    // His head relative to his middle, as drawn with no lift, then turned with him.
    let head = timberHeadPoint(coat: .ginger, catX: 0, pose: Pose(animation: pose.animation, frame: pose.frame))
    let offset = CGPoint(x: head.x - 64, y: head.y - (ground - 64))
    let turn = onIt ? timberAngle(t) : timberGingerSpin(t)
    let centre = timberGingerCentre(t)
    return CGPoint(
        x: centre.x + offset.x * cos(turn) - offset.y * sin(turn),
        y: centre.y + offset.x * sin(turn) + offset.y * cos(turn))
}

// MARK: - The calico

/// Her swats at the baubles: on the half-beat after ginger lands, then every beat 1 and 3 to bar 5.
let timberSwats: [Double] = [1.5] + (2..<10).map(Double.init)

func timberCalico(_ t: Double) -> Pose {
    let cue = TimberCue.self
    let swats = timberSwats + [cue.reset]
    if let swat = swats.last(where: { t >= $0 - swatHitsAfter }), t < swat + 0.35,
        let frame = clipFrame(swatClip.0, swatClip.1, t - swat + swatHitsAfter)
    {
        return Pose(animation: "swat-left", frame: frame)
    }
    if t < 0.35 { return Pose(animation: "sit", eyes: .gaze(-1, 0)) }
    if t < cue.look {
        // A glance up at him in the first bar, then back to the baubles.
        let glance = (t >= 1.4 && t < 2.0) || (t >= 6.4 && t < 7.0)
        return Pose(animation: "sit", eyes: glance ? .gaze(-1, -1) : .gaze(-1, 0))
    }
    if t < cue.look + 0.5 { return Pose(animation: "sit", eyes: .gaze(-1, -1)) }
    if t >= cue.drop && t < cue.crash { return Pose(animation: "sit", eyes: .named("hunting")) }
    if t >= cue.reset + 0.35 { return Pose(animation: "sit", eyes: .gaze(-1, -1)) }
    return Pose(animation: "sit", eyes: .named("fed-up"))
}

func timberCalicoHead(_ t: Double) -> CGPoint {
    let pose = timberCalico(t)
    return timberHeadPoint(coat: .calico, catX: timberCalicoX, pose: Pose(animation: pose.animation, frame: pose.frame))
}

// MARK: - The tree and what hangs on it

/// One bauble: where it hangs on the upright tree, in sprite pixels from the bottom of the pot's middle, its colour,
/// and where it comes to rest on the Dock after the fall.
struct TimberBauble {
    let dx: Double
    let height: Double
    let colour: String
    let rest: Double
}

let timberBaubles: [TimberBauble] = [
    TimberBauble(dx: 26, height: 15, colour: "red", rest: 250),
    TimberBauble(dx: -24, height: 15, colour: "blue", rest: 30),
    TimberBauble(dx: 12, height: 13, colour: "gold", rest: 300),
    TimberBauble(dx: 22, height: 27, colour: "purple", rest: 360),
    TimberBauble(dx: -20, height: 27, colour: "silver", rest: 70),
    TimberBauble(dx: 4, height: 25, colour: "red", rest: 410),
    TimberBauble(dx: 17, height: 40, colour: "gold", rest: 190),
    TimberBauble(dx: -16, height: 40, colour: "blue", rest: 120),
    TimberBauble(dx: 12, height: 53, colour: "purple", rest: 440),
    TimberBauble(dx: -11, height: 53, colour: "red", rest: 160),
]

/// The baubles she can reach, which she takes in turns.
let timberNear = [0, 3]

/// A bauble's hook on the upright tree, in screen points.
func timberHook(_ b: TimberBauble) -> CGPoint {
    CGPoint(x: timberTreeX + 2 + b.dx * spritePixel, y: ground - b.height * spritePixel)
}

/// How far a bauble swings on the tree, in radians: a sway with the tree, and a swing when she hits it.
func timberSwing(_ i: Int, _ t: Double) -> Double {
    var angle = 0.12 * sin(2 * .pi * t + Double(i))
    for (n, swat) in timberSwats.enumerated() where timberNear[n % 2] == i && t >= swat && t - swat < 1.5 {
        angle += wobble(t - swat, size: 0.5, decay: 4, speed: 14)
    }
    return angle
}

/// The bauble that shakes loose when ginger lands in the tree.
let timberLoose = 6

/// When a bauble leaves the tree, when it comes to rest on the Dock, and when it flies back up.
func timberBaubleTimes(_ i: Int) -> (falls: Double, lands: Double, back: Double) {
    let cue = TimberCue.self
    let back = cue.springs + 0.03 * Double(i)
    return i == timberLoose ? (cue.entry, cue.looseLands, back) : (cue.drop, timberRings[i].at, back)
}

/// Where a bauble's hook is in the world: on the tree, falling, bouncing on the Dock, flying back up, then on the tree
/// again. The loose one drops when ginger lands in the tree. The rest fly off when the tree falls.
func timberBaubleHook(_ i: Int, _ t: Double) -> CGPoint {
    let b = timberBaubles[i]
    let times = timberBaubleTimes(i)
    let loose = i == timberLoose
    let rest = CGPoint(x: b.rest, y: ground - 44)
    let onIt = { (t: Double) in onTree(timberHook(b), angle: timberAngle(t)) }
    let hanging = Timeline(until: times.falls, onIt)
    let falling: Timeline<CGPoint>
    if loose {
        // Straight down, faster as it goes.
        falling = hanging.then(until: times.lands) { t, from in
            let u = (t - times.falls) / (times.lands - times.falls)
            return CGPoint(x: lerp(from.x, rest.x, u), y: lerp(from.y, rest.y, u * u))
        }
    } else {
        let height = 40 + 90 * hash(i * 13)
        let pace = { (t: Double) in timberFall(t, lands: times.lands) }
        falling = hanging.fly(until: times.lands, to: rest, height: height, pace: pace)
    }
    let size = loose ? 30.0 : 26
    let decay = loose ? 6.0 : 7
    let resting = falling.follow(until: times.back) { t in
        CGPoint(x: rest.x, y: rest.y - bounce(t - times.lands, size: size, decay: decay, speed: 12))
    }
    return resting.fly(until: TimberCue.upright, height: 60, to: onIt).follow(onIt).at(t)
}

/// How far a bauble is turned: swinging on the tree, tumbling as it falls, tilted where it comes to rest, then
/// straight as it flies back.
func timberBaubleSpin(_ i: Int, _ t: Double) -> Double {
    let times = timberBaubleTimes(i)
    let loose = i == timberLoose
    let onIt = { (t: Double) in timberSwing(i, t) - timberAngle(t) }
    return Timeline(until: times.falls, onIt)
        .follow(until: times.lands) { t in
            loose
                ? 3 * ((t - times.falls) / (times.lands - times.falls))
                : 6 * timberFall(t, lands: times.lands) * (hash(i) - 0.5)
        }
        .follow(until: times.back) { _ in loose ? 0.3 : 0.4 * (hash(i * 3) - 0.5) }
        .follow(until: TimberCue.upright) { _ in 0 }
        .follow(onIt)
        .at(t)
}

func drawTimberBauble(_ b: TimberBauble, hook: CGPoint, spin: Double, ctx: CGContext) {
    let w = Double(sprite("timber-bauble-\(b.colour)").width) * spritePixel
    ctx.saveGState()
    ctx.translateBy(x: hook.x, y: hook.y)
    ctx.rotate(by: spin)
    drawSprite("timber-bauble-\(b.colour)", x: -w / 2, y: 0, ctx: ctx)
    ctx.restoreGState()
}

/// Where the star is in the world: on top of the tree, hugged to ginger's chest, worn on his head, flown back up,
/// then on top again.
func timberStar(_ t: Double) -> CGPoint {
    let cue = TimberCue.self
    let top = CGPoint(x: timberTreeX + 2, y: ground - timberTreeHeight * spritePixel - 22)
    let onIt = { (t: Double) in onTree(top, angle: timberAngle(t)) }
    return Timeline(until: cue.grab + 0.1, onIt)
        .follow(until: cue.landed) { t in
            // Hugged to his chest, turned with him.
            let centre = timberGingerCentre(t)
            let turn = t < cue.drop ? timberAngle(t) : timberGingerSpin(t)
            return CGPoint(x: centre.x + 30 * sin(turn), y: centre.y + 30 * cos(turn))
        }
        .follow(until: cue.springs) { t in
            let head = timberGingerHead(t)
            return CGPoint(x: head.x, y: head.y - 26)
        }
        .fly(until: cue.upright, height: 70) { t in
            let top = onIt(t)
            return CGPoint(x: top.x, y: top.y - 26)
        }
        .follow(onIt)
        .at(t)
}

func drawTimberStar(at middle: CGPoint, glow: Double, ctx: CGContext) {
    let star = sprite("timber-star")
    let size = Double(star.width) * spritePixel * (1 + 0.35 * glow)
    ctx.setFillColor(CGColor(srgbRed: 1, green: 0.9, blue: 0.5, alpha: 0.14 + 0.35 * glow))
    let halo = 44 + 50 * glow
    ctx.fillEllipse(in: CGRect(x: middle.x - halo / 2, y: middle.y - halo / 2, width: halo, height: halo))
    ctx.saveGState()
    ctx.interpolationQuality = .none
    drawImage(star, in: CGRect(x: middle.x - size / 2, y: middle.y - size / 2, width: size, height: size), ctx: ctx)
    ctx.restoreGState()
}

/// How brightly the star glows: a flare on frame 0 and on bar 5, and a long glow in the hero shot.
func timberStarGlow(_ t: Double) -> Double {
    let cue = TimberCue.self
    let flares = [0, cue.reach, cue.grab].map { t >= $0 ? exp(-(t - $0) * 5) : 0 }
    let hero = t >= cue.hero && t < cue.crash ? 0.8 * sin(.pi * clamp01((t - cue.hero) / (cue.crash - cue.hero))) : 0
    return (flares + [hero]).max() ?? 0
}

/// The tree's lights: a string across each of the lower 4 tiers, twinkling, chasing from bar 5, and dim while ginger
/// holds the star in the air.
func drawTimberLights(_ t: Double, ctx: CGContext) {
    let colours = [
        CGColor(srgbRed: 1, green: 0.3, blue: 0.3, alpha: 1), CGColor(srgbRed: 1, green: 0.85, blue: 0.3, alpha: 1),
        CGColor(srgbRed: 0.4, green: 0.7, blue: 1, alpha: 1), CGColor(srgbRed: 0.5, green: 1, blue: 0.5, alpha: 1),
    ]
    let chasing = t >= TimberCue.reach
    let beat = Int(((t - TimberCue.reach) / Score.beat).rounded(.down))
    let dim = t >= TimberCue.hero && t < TimberCue.crash
    let top = ground - timberTreeHeight * spritePixel
    var index = 0
    // Each string's row on the sprite and its half-width there, from stages/timber.py.
    for (row, half) in [(24.0, 14), (37.0, 19), (50.0, 24), (62.0, 28)] {
        for column in stride(from: -half, through: half, by: 3) {
            let droop = Double(half * half - column * column) / Double(half * half) * 2.5
            let x = timberTreeX + Double(column) * spritePixel
            let y = top + (row + droop) * spritePixel
            let pattern =
                chasing ? ((index + beat) % 3 == 0 ? 1 : 0.35) : 0.55 + 0.45 * sin(t * 3 + Double(index) * 1.7)
            let glow = dim ? 0.15 : pattern
            let colour = colours[index % colours.count]
            ctx.setFillColor(colour.copy(alpha: 0.35 * glow)!)
            ctx.fill(CGRect(x: x - 4, y: y - 4, width: 12, height: 12))
            ctx.setFillColor(colour.copy(alpha: 0.4 + 0.6 * glow)!)
            ctx.fill(CGRect(x: x, y: y, width: spritePixel, height: spritePixel))
            index += 1
        }
    }
}

/// The tree with its lights, and everything that hangs on it or comes off it: the baubles, the star and ginger.
struct TimberTree: Layer {
    /// The story's time, which runs apart from the video's in the flash-forward.
    let time: Double
    var depth: Depth { .desktop }

    func draw(in shot: Shot, t _: Double, ctx: CGContext) {
        let t = time
        let angle = timberAngle(t)
        ctx.saveGState()
        // Lying down, it lies across the Dock, and the needles below the Dock are hidden.
        if angle > 0.6 { ctx.clip(to: CGRect(x: -1000, y: -2000, width: 3000, height: 2000 + dockFrame.maxY)) }
        ctx.translateBy(x: timberTreeX, y: ground)
        ctx.rotate(by: angle)
        ctx.translateBy(x: -timberTreeX, y: -ground)
        let w = timberTreeWidth * spritePixel
        let h = timberTreeHeight * spritePixel
        drawSprite("timber-tree", x: timberTreeX - w / 2, y: ground - h, ctx: ctx)
        drawTimberLights(t, ctx: ctx)
        ctx.restoreGState()

        for i in timberBaubles.indices {
            drawTimberBauble(timberBaubles[i], hook: timberBaubleHook(i, t), spin: timberBaubleSpin(i, t), ctx: ctx)
        }
        // The star in front of ginger, so his hat never hides it.
        drawGinger(t, ctx: ctx)
        drawTimberStar(at: timberStar(t), glow: timberStarGlow(t), ctx: ctx)
    }

    /// Ginger, turned with the tree while he is on it and spinning while he is off it, with his hat on.
    func drawGinger(_ t: Double, ctx: CGContext) {
        let cue = TimberCue.self
        let onIt = t < cue.drop || t >= cue.upright
        let pose = timberWithEyes(onIt ? timberGingerPose(t) : timberGingerFlying(t))
        let centre = timberGingerCentre(t)
        let turn = onIt ? timberAngle(t) : timberGingerSpin(t)
        ctx.saveGState()
        ctx.translateBy(x: centre.x, y: centre.y)
        ctx.rotate(by: turn)
        // Drawn as if sitting on the ground at the origin, so his shadow falls on his perch.
        ctx.translateBy(x: -64, y: 64 - ground)
        drawCat(coat: .ginger, catX: 0, pose: pose, t: t, ctx: ctx)
        let wearing = t < cue.drop || t >= cue.hatHome
        if wearing {
            let head = timberHeadPoint(coat: .ginger, catX: 0, pose: Pose(animation: pose.animation, frame: pose.frame))
            drawHeadwear(.hat, at: head, ctx: ctx)
        }
        ctx.restoreGState()
    }
}

/// The calico's antlers, and ginger's hat whenever it is not on him: flying off him, on her, and flying back.
struct TimberHeadwear: Layer {
    /// The story's time, which runs apart from the video's in the flash-forward.
    let time: Double
    var depth: Depth { .front }

    func draw(in shot: Shot, t _: Double, ctx: CGContext) {
        let t = time
        let cue = TimberCue.self
        let her = timberCalicoHead(t)
        drawHeadwear(.antlers, at: her, ctx: ctx)
        if t >= cue.drop && t < cue.hatLands {
            let from = timberGingerHead(cue.drop)
            let u = clamp01(
                remap(t, [(cue.drop, 0), (cue.hero, 0.55), (cue.heroEnds, 0.65), (cue.hatLands, 1)]))
            let to = CGPoint(x: her.x, y: her.y - 4)
            drawHeadwear(.hat, at: thrown(from, to, u, height: 100), spin: 4 * .pi * u, ctx: ctx)
        } else if t >= cue.hatLands && t < cue.hatBack {
            drawHeadwear(.hat, at: CGPoint(x: her.x, y: her.y - 4), ctx: ctx)
        } else if t >= cue.hatBack && t < cue.hatHome {
            let u = easeInOut((t - cue.hatBack) / (cue.hatHome - cue.hatBack))
            let from = CGPoint(x: her.x, y: her.y - 4)
            drawHeadwear(.hat, at: thrown(from, timberGingerHead(t), u, height: 60), spin: -2 * .pi * u, ctx: ctx)
        }
    }
}

// MARK: - Snow

/// The time the snow falls by: slowed in the slow motion, then a flurry to catch up as the tree lands, so it still
/// falls a whole number of times a loop.
func timberSnowTime(_ t: Double) -> Double {
    remap(t, [(TimberCue.slow, TimberCue.slow), (TimberCue.drop, 13.4), (TimberCue.crash, 13.9), (16.5, 16.5)])
}

/// Snow falling past, behind the tree or in front of the cats. Each flake falls a whole number of times a loop.
struct TimberSnow: Layer {
    let depth: Depth
    /// The story's time, which runs apart from the video's in the flash-forward.
    let time: Double

    func draw(in shot: Shot, t _: Double, ctx: CGContext) {
        let t = time
        let fall = 860.0
        let loop = TimberCue.end
        let s = timberSnowTime(t)
        let front = depth == .front
        for i in 0..<(front ? 34 : 70) {
            let seed = i * 2 + (front ? 1 : 0)
            let laps = 1 + Int(hash(seed * 7) * 3)
            let y = (hash(seed * 3) * fall + s / loop * fall * Double(laps)).truncatingRemainder(dividingBy: fall)
            let x = -20 + hash(seed * 5) * 520 + 10 * sin(2 * .pi * s / loop * Double(laps) + Double(seed))
            let size = front && hash(seed * 11) > 0.7 ? spritePixel * 2 : spritePixel
            ctx.setFillColor(CGColor(gray: 1, alpha: front ? 0.9 : 0.55))
            ctx.fill(CGRect(x: x, y: ground + 40 - fall + y, width: size, height: size))
        }
    }
}

/// Snow lying along the top of the Dock and heaped round the pot, and the puff it makes when the tree lands.
struct TimberSnowCover: Layer {
    /// The story's time, which runs apart from the video's in the flash-forward.
    let time: Double
    var depth: Depth { .desktop }

    func draw(in shot: Shot, t _: Double, ctx: CGContext) {
        let t = time
        let p = spritePixel
        ctx.setFillColor(CGColor(srgbRed: 0.96, green: 0.98, blue: 1, alpha: 0.95))
        var x = 0.0
        while x < 300 {
            let bump = (hash(Int(x)) * 2).rounded() * p
            ctx.fill(CGRect(x: x, y: ground - p - bump, width: p, height: p + bump))
            x += p
        }
        for i in 0..<9 {
            let dx = Double(i - 4) * p
            let heap = (4 - abs(Double(i - 4))) * p
            ctx.fill(CGRect(x: timberTreeX + dx, y: ground - p - heap * 0.6, width: p, height: p + heap * 0.6))
        }
        // The puff off the Dock when the tree lands.
        let age = t - TimberCue.crash
        guard age >= 0 && age < 1.2 else { return }
        let fade = clamp01((1.2 - age) / 0.5)
        for i in 0..<70 {
            let along = 120 + 330 * hash(i * 17)
            let angle = -Double.pi * (0.15 + 0.7 * hash(i * 29))
            let speed = 60 + 220 * hash(i * 31)
            let px = along + cos(angle) * speed * age
            let py = ground - 6 + sin(angle) * speed * age + 260 * age * age
            ctx.setFillColor(CGColor(srgbRed: 0.97, green: 0.99, blue: 1, alpha: 0.9 * fade))
            ctx.fill(CGRect(x: px, y: min(py, ground - 2), width: p, height: p))
        }
    }
}

/// Big out-of-focus flakes drifting past the lens, and in the close-ups the tree's lights as soft circles, in video
/// pixels. The look blurs them.
func timberLens(_ t: Double, bokeh: Bool) -> (CGContext) -> Void {
    { ctx in
        let s = timberSnowTime(t)
        for i in 0..<7 {
            let laps = 1 + Int(hash(i * 41) * 2)
            let y = (hash(i * 43) * 2300 + s / TimberCue.end * 2300 * Double(laps)).truncatingRemainder(
                dividingBy: 2300)
            let x = hash(i * 47) * width + 40 * sin(2 * .pi * s / TimberCue.end * Double(laps) + Double(i))
            let r = 14 + 22 * hash(i * 53)
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.55))
            ctx.fillEllipse(in: CGRect(x: x - r, y: y - 200 - r, width: r * 2, height: r * 2))
        }
        guard bokeh else { return }
        let colours = [
            CGColor(srgbRed: 1, green: 0.4, blue: 0.35, alpha: 0.35),
            CGColor(srgbRed: 1, green: 0.85, blue: 0.4, alpha: 0.35),
            CGColor(srgbRed: 0.45, green: 0.7, blue: 1, alpha: 0.35),
        ]
        for i in 0..<6 {
            let x = 80 + Double(i) * 190 + 30 * sin(t * 0.7 + Double(i))
            let y = 1700 + 90 * hash(i * 59)
            let r = 46 + 30 * hash(i * 61)
            ctx.setFillColor(colours[i % 3])
            ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
        }
    }
}

/// Black bars at the top and bottom for the slow motion, sliding in on the hush and out on the crash.
struct TimberLetterbox: Layer {
    /// The story's time, which runs apart from the video's in the flash-forward.
    let time: Double
    var depth: Depth { .screen }

    func draw(in shot: Shot, t _: Double, ctx: CGContext) {
        let t = time
        let cue = TimberCue.self
        let bar = 200 * (ramp(t, cue.slow, cue.hush, 0, 1) - ramp(t, cue.crash, cue.crash + 0.3, 0, 1))
        guard bar > 0.5 else { return }
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: bar))
        ctx.fill(CGRect(x: 0, y: height - bar, width: width, height: bar))
    }
}

// MARK: - The edit

/// A camera on a point of the desktop, by its middle.
func timberCamera(_ x: Double, _ y: Double, zoom: Double) -> Camera {
    Camera(x: x, zoom: zoom, below: 260, middle: y)
}

/// The wide shot: the whole tree, with the Dock low enough to clear TikTok's caption.
let timberWide = timberCamera(236, 632, zoom: 1.0)

/// The camera for each stretch of the edit, and how much of the frame is out of focus behind.
func timberCameraAt(_ t: Double) -> (camera: Camera, blur: Double, bokeh: Bool) {
    let cue = TimberCue.self
    let ginger = timberGingerCentre(t)
    let calico = CGPoint(x: timberCalicoX + 64, y: ground - 70)
    switch t {
    case ..<cue.closeOnHer:
        // After the flash-forward: close on ginger landing in the tree, with the star below the caption.
        let zoom = lerp(1.8, 1.9, (t - cue.flash) * 2)
        return (timberCamera(timberGingerX + 74, ground - timberPerches[0] * spritePixel - 138, zoom: zoom), 8, true)
    case ..<cue.pullBack:
        return (timberCamera(calico.x - 10, calico.y - 10, zoom: lerp(2.3, 2.4, (t - cue.closeOnHer) * 2)), 8, true)
    case ..<cue.pushIn:
        // A pull back from the tree to the whole of it on the Dock, with both cats.
        let u = easeInOut(clamp01(t - cue.pullBack))
        return (timberCamera(lerp(200, 236, u), lerp(540, timberWide.middle!, u), zoom: lerp(1.5, 1, u)), 2, false)
    case ..<cue.reach:
        let face = timberGingerHead(t)
        let u = easeInOut((t - cue.pushIn) / (cue.reach - cue.pushIn))
        return (timberCamera(face.x, lerp(560, face.y + 40, u), zoom: lerp(1.6, 2.6, u)), 6, true)
    case ..<cue.look:
        let star = timberStar(t)
        let face = timberGingerHead(t)
        return (timberCamera((star.x + face.x) / 2, (star.y + face.y) / 2 + 20, zoom: 3.1), 10, true)
    case ..<cue.whip:
        return (timberCamera(calico.x - 10, calico.y - 20, zoom: 2.6), 8, true)
    case ..<cue.grab:
        // A whip up from her to him.
        let u = easeInOut(clamp01((t - cue.whip) / 0.3))
        let to = CGPoint(x: ginger.x, y: ginger.y - 20)
        let p = lerp(CGPoint(x: calico.x - 10, y: calico.y - 20), to, u)
        return (timberCamera(p.x, p.y, zoom: lerp(2.6, 2.0, u)), 6, false)
    case ..<cue.drop:
        let push = lerp(1.35, 1.5, clamp01(t - cue.slow))
        return (timberCamera(200, 560, zoom: push), 3, false)
    case ..<cue.hero:
        return (timberWide, 2, false)
    case ..<cue.heroEnds:
        return (timberCamera(ginger.x, ginger.y - 10, zoom: 2.6), 10, false)
    case ..<cue.reset:
        return (timberWide, 2, false)
    default:
        return (timberCamera(230, 600, zoom: 1.25), 3, false)
    }
}

/// Frame 0 to `TimberCue.flash` flashes forward to the fall, in slow motion, with a crack on frame 0. Then the story.
func timberScene(_ t: Double) -> Shot {
    let cue = TimberCue.self
    if t < cue.flash {
        var shot = timberStory(cue.flashFrom + t * cue.flashSpeed)
        shot.shake = shake(t, 0, 14)
        shot.flash = 0.4 * exp(-t * 9)
        shot.camera.zoom *= 1 + punch(t, 0, 0.06) + punch(t, 0.5, 0.04)
        return shot
    }
    var shot = timberStory(t)
    shot.shake += shake(t, cue.entry, 16)
    shot.flash += t < cue.flash + 0.2 ? 0.3 * exp(-(t - cue.flash) * 14) : 0
    return shot
}

/// The story, at `t` seconds into it.
func timberStory(_ t: Double) -> Shot {
    let cue = TimberCue.self
    var shot = Shot()
    shot.coat = .calico
    shot.catX = timberCalicoX
    shot.pose = timberWithEyes(timberCalico(t))
    let view = timberCameraAt(t)
    var camera = view.camera
    camera.zoom *= 1 + punch(t, cue.entry, 0.05) + punch(t, cue.reach, 0.05) + punch(t, cue.drop, 0.06)
    let drift = handheld(t, 2.5)
    camera.x += drift.x
    camera.middle = camera.middle.map { $0 + drift.y }
    shot.camera = camera
    shot.shake = shake(t, cue.drop, 14) + shake(t, cue.crash, 24) + shake(t, cue.springs, 8)
    shot.flash = flash(t, cue.drop, 0.5, decay: 10) + flash(t, cue.crash, 0.35, decay: 9)

    shot.add(TimberSnow(depth: .desktop, time: t))
    shot.add(TimberSnowCover(time: t))
    shot.add(TimberTree(time: t))
    shot.add(TimberHeadwear(time: t))
    shot.add(TimberSnow(depth: .front, time: t))
    if t >= cue.reach {
        for (i, x) in [60.0, 140, 220, 100].enumerated() {
            shot.add(Confetti(at: CGPoint(x: x, y: ground - 300), age: t - cue.reach - Double(i) * 0.05, seed: 80 + i))
        }
    }
    shot.add(TimberLetterbox(time: t))

    let drained = ramp(t, cue.slow, cue.drop, 0, 1) - (t >= cue.crash ? 1 : 0)
    shot.look = Look(
        grade: Grade.mix(.dusk, .drained, max(0, drained) * 0.8), backgroundBlur: view.blur, backgroundZoom: 1.04,
        foreground: timberLens(t, bokeh: view.bokeh), foregroundBlur: 7, bloom: 0.4, grain: 0.035,
        vignette: t >= cue.slow && t < cue.crash ? 1.5 : 1.1)
    return shot
}

// MARK: - Captions

let timberCaptionLines: [(Double, String)] = [
    (0, "*3 times*. today."),
    (TimberCue.pullBack, "she wanted a\n*quiet* christmas"),
    (TimberCue.pushIn, "it's *always*\nthe ginger one"),
    (TimberCue.look, ""),
    (TimberCue.drop, "*timber*"),
    (TimberCue.crash, "how many times has\n*yours* gone over?"),
    // Nothing, so the question squashes out before the loop's hook.
    (TimberCue.end - 0.25, ""),
]

/// Her swats knock the captions about, and so do the drop, the crash and the reset, harder.
let timberHits: [(at: Double, big: Bool)] =
    [(at: 0.5, big: false), (at: TimberCue.looseLands, big: false)] + timberSwats.map { (at: $0, big: false) }
    + [0, TimberCue.entry, TimberCue.drop, TimberCue.crash, TimberCue.reset].map { (at: $0, big: true) }

let timberPixelCaptions = PixelCaptions(timberCaptionLines, hits: timberHits, impacts: [TimberCue.drop])

#endif

// MARK: - Sound effects

#if SOUND
extension Effects {
    /// The tree's creaks as he climbs and it leans, the crack as it goes, the crash, and a spring as it stands back up.
    func timber() {
        let cue = TimberCue.self
        timberCrack(0)
        timberCreak(cue.entry, length: 0.5, gain: 0.5)
        tick(cue.entry, gain: 0.4)
        for climb in cue.climbs { timberCreak(climb + 0.3, length: 0.5, gain: 0.4) }
        timberCreak(cue.pushIn, length: 0.5, gain: 0.35)
        timberCreak(cue.grab, length: 1.0, gain: 0.5)
        timberCreak(cue.slow, length: 1.0, gain: 0.6, slowing: true)
        timberCrack(cue.drop)
        timberCrash(cue.crash)
        pop(cue.hatLands, 0.8)
        timberSpring(cue.springs)
        pop(cue.hatHome, 1.1)
    }

    /// Wood straining: a run of small knocks through a hollow ring, closer together then further apart.
    func timberCreak(_ at: Double, length: Double, gain: Double, slowing: Bool = false) {
        var knocks: [Double] = []
        var k = 0.0
        while k < length {
            knocks.append(k)
            let u = k / length
            k += slowing ? lerp(0.018, 0.07, u) : 0.025 + 0.02 * sin(.pi * u)
        }
        track.add(at: at, length: length + 0.05, gain: gain) { u in
            var sum = 0.0
            for knock in knocks where u >= knock && u - knock < 0.03 {
                let since = u - knock
                sum +=
                    sin(2 * .pi * 230 * since) * exp(-since * 90) + 0.5 * sin(2 * .pi * 410 * since) * exp(-since * 140)
            }
            return sum * sin(.pi * min(1, u / length))
        }
    }

    /// The pot tipping past saving: a dry crack and a low knock.
    func timberCrack(_ at: Double) {
        var noise = Noise(state: seed &+ 77)
        var filter = LowPass()
        track.add(at: at, length: 0.12, gain: 0.7) { u in filter(noise.next(), cutoff: 6000) * exp(-u * 40) }
        track.add(at: at, length: 0.25, gain: 0.6, glide(from: 160, to: 70, over: 0.2) >>> { $0 * exp(-$1 * 14) })
    }

    /// The tree landing on the Dock: a heavy thud and the needles' rustle.
    func timberCrash(_ at: Double) {
        track.add(at: at, length: 0.5, gain: 1.1, glide(from: 120, to: 38, over: 0.4) >>> { $0 * exp(-$1 * 7) })
        var noise = Noise(state: seed &+ 91)
        var filter = LowPass()
        track.add(at: at, length: 0.7, gain: 0.45) { u in
            filter(noise.next(), cutoff: 2600 * exp(-u * 3) + 300) * exp(-u * 5)
        }
        tick(at, gain: 0.5)
    }

    /// A cartoon spring as the tree stands back up: a twang that bends up and wobbles.
    func timberSpring(_ at: Double) {
        var phase = 0.0
        track.add(at: at, length: 0.7, gain: 0.22) { u in
            let pitch = 170 + 260 * (1 - exp(-u * 8)) + 40 * sin(2 * .pi * 11 * u) * exp(-u * 3)
            phase += pitch / sampleRate
            return (sin(2 * .pi * phase) + 0.3 * triangle(phase * 2)) * exp(-u * 4)
        }
    }
}
#endif
