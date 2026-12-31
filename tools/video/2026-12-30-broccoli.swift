// Broccoli: Hazel leaves Benjie with his broccoli. He sneaks a bag of cheese puffs instead. She is deaf and asleep, but each
// crunch shakes the whole Mac, and that she can feel.

import Foundation

struct BroccoliVideo: Video {
    let name = "broccoli"
    #if PICTURE
    var captions: [(Double, String)] { [] }
    var pixelCaptions: PixelCaptions? { broccoliLines }
    func scene(_ t: Double) -> Shot { broccoliScene(t) }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.broccoli() }
    func musicParts(_ parts: Set<Part>) -> Track { broccoliMusic(parts) }
    #endif
}

enum BroccoliCue {
    /// He turns to the broccoli, licks it, and thinks about it.
    static let turns = 1.5
    static let lick = 1.85
    static let yuck = 2.2
    static let leaves = 3.0
    /// He looks the other way, at what has been there all along, and it glows.
    static let looks = 4.1
    static let glows = 4.55
    static let dive = 5.5
    static let out = 6.2
    /// 1 crunch, and he stops to see if she heard.
    static let test = 7.0
    static let listens = 7.25
    /// Both of them in 1 picture: he crunches, she bounces.
    static let both = 8.0
    static let crunches = [9.0, 10.0, 11.0, 11.5]
    static let jumps = [3.0, 6, 9, 13]
    static let muffled = 12.0
    static let eyeOpens = 12.25
    /// The camera is on him, and she has gone by the time it comes back.
    static let gone = 12.98
    static let lastCrunch = 13.0
    static let shadow = 13.2
    static let notices = 13.6
    /// The shadow shrinks to the cat who cast it.
    static let caught = 14.0
    static let hop = 14.75
    static let hidden = 15.15
    static let tinyCrunch = 16.0
    static let paw = 16.5
    static let flick = 17.0
    static let plug = 17.6
    /// The broccoli goes down a notch at each.
    static let greens = [18.0, 18.4]
    static let shudder = 18.1
    static let outAgain = 18.55
    /// More broccoli lands on frame 0.
    static let seconds = 18.8
}

#if PICTURE
import CoreGraphics

/// What Hazel says is green. What Benjie thinks is orange.
let broccoliLines: PixelCaptions = {
    typealias Cue = BroccoliCue
    let green = hexColour(0x4FA83F)
    return PixelCaptions(
        [
            (0, "eat your\n*broccoli*"), (2.75, ""), (Cue.leaves, "*all*\nof it"), (4.3, ""),
            (Cue.both, "she's\n*deaf*"), (Cue.crunches[1], "she'll never\n*know*"), (11.8, ""),
            (Cue.hidden, "*hidden*"), (Cue.flick, ""), (Cue.plug, "*all*\nof it"), (Cue.seconds, "have\n*seconds*"),
            (19.72, ""),
        ],
        hits: ([0] + Cue.crunches + [Cue.plug]).map { (at: $0, big: false) },
        impacts: [Cue.crunches[1], Cue.plug, Cue.seconds],
        pulseFrom: .infinity, colours: ["broccoli": green, "all": green, "seconds": green],
        cuts: [Cue.crunches[1], Cue.seconds, 19.72], slam: 1.15)
}()

/// Where things stand, by their middles. Nothing moves house: the bag is at the edge of the picture from frame 0.
enum BroccoliPlace {
    static let bag = 68.0
    static let benjie = 160.0
    static let plate = 256.0
    static let mum = 346.0
    static let bed = 312.0
    /// The top of the window she sleeps on.
    static let bedTop = 592.0
}

/// A sprite that stands `lift` points above the Dock with its middle at `x`, turned by `turn` radians about its own.
func drawBroccoliProp(
    _ name: String, x: Double, lift: Double = 0, turn: Double = 0, squash: Double = 0, ctx: CGContext
) {
    let image = sprite("broccoli-\(name)")
    let w = Double(image.width) * spritePixel
    let h = Double(image.height) * spritePixel
    ctx.saveGState()
    ctx.translateBy(x: x, y: ground - lift)
    ctx.scaleBy(x: 1 + squash * 0.6, y: 1 - squash)
    ctx.translateBy(x: 0, y: -h / 2)
    ctx.rotate(by: turn)
    drawSprite("broccoli-\(name)", x: -w / 2, y: -h / 2, ctx: ctx)
    ctx.restoreGState()
}

/// Crumbs that burst from a bite, then fall. `power` is how far they go.
func drawBroccoliCrumbs(at point: CGPoint, age: Double, power: Double, seed: Int, green: Bool = false, ctx: CGContext) {
    guard age >= 0, age < 0.7 else { return }
    for i in 0..<Int(10 + 10 * power) {
        let angle = -Double.pi * (0.05 + 0.9 * hash(seed * 37 + i))
        let speed = (70 + 170 * hash(seed * 19 + i)) * power
        let x = point.x + cos(angle) * speed * age
        let y = point.y + sin(angle) * speed * age + 420 * age * age
        ctx.setFillColor(
            hexColour(
                green ? (i % 3 == 0 ? 0x173D24 : 0xC4F07C) : i % 3 == 0 ? 0xF0A01E : 0xFFD640,
                alpha: clamp01((0.7 - age) / 0.2)))
        ctx.fill(CGRect(x: x, y: min(y, ground - 4), width: spritePixel, height: spritePixel))
    }
}

/// Hazel's cushion on a small window, over the Dock. She is thrown up by each crunch, and `asleep` is false once she has gone.
func drawBroccoliBed(_ t: Double, asleep: Bool, ctx: CGContext) {
    typealias Cue = BroccoliCue
    let top = BroccoliPlace.bedTop
    var lift = 0.0
    var jolt = 0.0
    for (at, size) in zip(Cue.crunches, Cue.jumps) where t >= at {
        lift = hop(t - at, height: size)
        jolt = shake(t, at, size / 2) * sin(t * 90)
    }
    let window = MacWindow(
        frame: CGRect(x: BroccoliPlace.bed - 84, y: top + jolt, width: 168, height: 56), title: "nap")
    window.draw(ctx: ctx) {
        ctx.setFillColor(hexColour(0xF4F4F6))
        ctx.fill(window.inside)
    }
    ctx.saveGState()
    ctx.translateBy(x: 0, y: top + jolt - ground)
    let landed = t - 0.32 - (Cue.crunches.last { $0 + 0.32 <= t } ?? -9)
    drawBroccoliProp("cushion", x: BroccoliPlace.bed, squash: 0.35 * exp(-landed * 14), ctx: ctx)
    if asleep {
        var pose = Pose(animation: "sleep", frame: Int(t / 0.8) % 2)
        pose.lift = 2 + lift
        if t >= Cue.eyeOpens {
            pose.sprite = t < Cue.eyeOpens + 0.1 ? "broccoli-hazel-eye-half" : "broccoli-hazel-eye-open"
        } else {
            // Her Zs stop while she is in the air.
            pose.effects = lift > 0 ? [] : ["sleep"]
            pose.effectsRise = Int(t * 2) % 2
        }
        drawCat(coat: .calico, catX: BroccoliPlace.bed - 72, pose: pose, t: t, ctx: ctx)
    }
    ctx.restoreGState()
}

/// Hazel's shadow, `scale` times her size, with its middle at `x`, and her `eyes` in it, from 0 for shut to 1.
func drawBroccoliShadow(x: Double, scale: Double, alpha: Double, eyes: Double, ctx: CGContext) {
    let shape = sprite("broccoli-hazel-shadow")
    let w = Double(shape.width) / 4 * spritePixel * scale
    let h = Double(shape.height) / 4 * spritePixel * scale
    let box = CGRect(x: x - w / 2, y: ground - h, width: w, height: h)
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    ctx.interpolationQuality = .none
    drawImage(shape, in: box, ctx: ctx)
    ctx.setBlendMode(.sourceAtop)
    ctx.setFillColor(hexColour(0x0A1030))
    ctx.fill(box)
    ctx.endTransparencyLayer()
    ctx.restoreGState()
    guard eyes > 0 else { return }
    // They open from the middle of the eyes, 12 rows down the drawing.
    let middle = box.minY + 12 * spritePixel * scale
    let open = 5 * spritePixel * scale * eyes
    ctx.saveGState()
    ctx.clip(to: CGRect(x: box.minX, y: middle - open, width: w, height: 2 * open))
    ctx.interpolationQuality = .none
    drawImage(sprite("broccoli-hazel-eyes"), in: box, ctx: ctx)
    ctx.restoreGState()
}

/// Light turning slowly behind the bag, fading as it goes, and only above the Dock.
func drawBroccoliGlory(at centre: CGPoint, t: Double, strength: Double, ctx: CGContext) {
    ctx.saveGState()
    ctx.setAlpha(strength)
    ctx.clip(to: CGRect(x: 0, y: 0, width: 2000, height: ground))
    let glow = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [
            hexColour(0xFFF7CC, alpha: 0.95), hexColour(0xFFF2B0, alpha: 0.5), hexColour(0xFFF2B0, alpha: 0),
        ] as CFArray, locations: [0, 0.35, 1])!
    func shine(_ radius: Double) {
        ctx.drawRadialGradient(
            glow, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: radius, options: [])
    }
    shine(150)
    for i in 0..<12 {
        let a = Double(i) * .pi / 6 + t * 0.25
        ctx.move(to: centre)
        ctx.addLine(to: CGPoint(x: centre.x + 900 * cos(a), y: centre.y + 900 * sin(a)))
        ctx.addLine(to: CGPoint(x: centre.x + 900 * cos(a + 0.26), y: centre.y + 900 * sin(a + 0.26)))
        ctx.closePath()
    }
    ctx.clip()
    shine(420)
    ctx.restoreGState()
}

/// Benjie eating: a puff in his mouth, wide open just before each bite, then chewing, and another puff from the bag.
func broccoliEating(_ t: Double, bites: [Double]) -> String {
    if let next = bites.first(where: { $0 > t }), next - t < 0.12 { return "open" }
    guard let last = bites.last(where: { $0 <= t }) else { return "hold" }
    let since = t - last
    let another = bites.contains { $0 > t }
    if since < 0.1 { return "crunch" }
    if another && since > 0.3 { return "hold" }
    return "chew-\(Int(since / 0.09) % 2)"
}

/// The camera, which never cuts. Each move has a reason: what he looks at, what she does, or what he has not noticed.
func broccoliCamera(_ t: Double) -> Camera {
    let table = Camera(x: 252, zoom: 1.4, feet: 1290, below: 60)
    let room = Camera(x: 209, zoom: 1.15, feet: 1340, below: 60)
    let moves: [(from: Double, to: Double, camera: Camera)] = [
        // In on the lick, and back out for her.
        (1.15, 1.75, Camera(x: 200, zoom: 1.9, feet: 1400, below: 60)),
        (2.7, 3.3, room),
        // Where he looks: the bag, then her, asleep.
        (4.15, 4.85, Camera(x: 118, zoom: 1.95, feet: 1450, below: 60)),
        (7.35, 8.0, Camera(x: 216, zoom: 1.25, feet: 1400, below: 60)),
        (9.0, 11.5, Camera(x: 222, zoom: 1.33, feet: 1400, below: 60)),
        // Her eye, then him, who missed it, then back to see that she has gone.
        (11.75, 12.25, Camera(x: 290, zoom: 2.7, below: 60, middle: 566)),
        (12.55, 12.97, Camera(x: 117, zoom: 2.2, feet: 1400, below: 60)),
        (13.08, 13.75, Camera(x: 222, zoom: 1.4, feet: 1400, below: 60)),
        (14.0, 14.35, table),
        // Room for the jump, and for the broccoli. In again at the end.
        (14.65, 15.1, room),
        (18.5, 19.15, table),
    ]
    return moves.reduce(table) { .blend($0, $1.camera, easeInOut((t - $1.from) / ($1.to - $1.from))) }
}

func broccoliScene(_ t: Double) -> Shot {
    typealias Cue = BroccoliCue
    typealias Place = BroccoliPlace
    var shot = Shot()
    let high = 42 * spritePixel
    shot.camera = broccoliCamera(t)
    shot.catX = Place.benjie - 64
    shot.draw(.desktop) { ctx in
        MacDock.drawGround(ctx: ctx)
        MacDock.draw(ctx: ctx)
    }
    func prop(
        _ name: String, x: Double, lift: Double = 0, turn: Double = 0, squash: Double = 0, _ depth: Depth = .front
    ) {
        shot.draw(depth) { drawBroccoliProp(name, x: x, lift: lift, turn: turn, squash: squash, ctx: $0) }
    }
    func crumbs(_ at: Double, _ power: Double, seed: Int) {
        shot.draw(.front) {
            drawBroccoliCrumbs(
                at: CGPoint(x: Place.benjie, y: ground - 56), age: t - at, power: power, seed: seed, ctx: $0)
        }
    }

    // Shallow focus while the camera is close. Only the wallpaper goes soft.
    let close = max(
        easeInOut(clamp01((t - 1.15) / 0.6)) * (1 - easeInOut(clamp01((t - 2.7) / 0.6))),
        easeInOut(clamp01((t - 11.75) / 0.5)) * (1 - easeInOut(clamp01((t - 12.55) / 0.42))))
    if close > 0.02 {
        var look = Look()
        look.grade = Grade()
        look.backgroundBlur = 14 * close
        look.bloom = 0
        look.grain = 0
        look.reflection = false
        shot.look = look
    }

    // Her bed.
    let asleep = t >= Cue.dive - 0.4 && t < Cue.gone
    shot.draw(.desktop) { drawBroccoliBed(t, asleep: asleep, ctx: $0) }

    // The bag, with him in front of it, or inside it behind its front.
    let inside =
        (t >= Cue.dive + 0.256 && t < Cue.out + 0.16) || (t >= Cue.hop + 0.256 && t < Cue.outAgain + 0.16)
    let glow = clamp01((t - Cue.glows) / 0.3) * (1 - clamp01((t - Cue.dive - 0.1) / 0.3))
    if glow > 0 {
        shot.draw(.desktop) {
            drawBroccoliGlory(at: CGPoint(x: Place.bag, y: ground - 84), t: t, strength: glow, ctx: $0)
        }
    }
    let shudder = t >= Cue.shudder && t < Cue.shudder + 0.3
    let rummage = t >= Cue.dive + 0.4 && t < Cue.out
    func knock(_ at: Double, _ size: Double) -> Double { t >= at ? size * exp(-(t - at) * 12) : 0 }
    let bite = ([Cue.test] + Cue.crunches).last { $0 <= t } ?? -9
    prop(
        "bag",
        x: Place.bag + (shudder ? (Int((t - Cue.shudder) / 0.055) % 2 == 0 ? -6 : 6) : 0)
            + (rummage ? sin(t * 26).rounded() * 2 : 0),
        lift: bounce(t - bite, size: 12, decay: 9, speed: 16),
        turn: wobble(t - Cue.tinyCrunch, size: 0.03, decay: 9, speed: 50),
        squash: knock(Cue.dive + 0.4, 0.1) + knock(Cue.out, 0.08) + knock(Cue.hidden, 0.1) + knock(Cue.plug, 0.16)
            + knock(Cue.greens[0], 0.05) + knock(Cue.greens[1], 0.05) + knock(Cue.outAgain, 0.08),
        inside ? .front : .desktop)

    // The plate and the broccoli: off the plate, over, and into the bag like a cork.
    let launched = t - Cue.flick
    let thump = bounce(t - bite, size: 14, decay: 9, speed: 16)
    if launched < 0 {
        prop(
            "plate", x: Place.plate, lift: bounce(t - 0.05, size: 14, decay: 7, speed: 14) + thump,
            squash: 0.16 * exp(-t * 16))
    } else {
        prop(
            "dish", x: Place.plate, lift: bounce(launched, size: 12, decay: 8, speed: 18),
            turn: wobble(launched, size: 0.1, decay: 7, speed: 26))
        if t < Cue.outAgain {
            let bitten = Cue.greens.reduce(0) { $0 + easeOut(clamp01((t - $1) / 0.12)) }
            let u = clamp01(launched / (Cue.plug - Cue.flick))
            let p = thrown(CGPoint(x: Place.plate, y: -12), CGPoint(x: Place.bag, y: -high + 36), u, height: 150)
            prop(
                "floret", x: p.x, lift: -p.y - 34 * bitten, turn: -2 * .pi * (u * 16).rounded() / 16, .desktop)
        }
    }
    for (i, at) in Cue.greens.enumerated() {
        shot.draw(.front) {
            drawBroccoliCrumbs(
                at: CGPoint(x: Place.bag, y: ground - high - 20), age: t - at, power: 1.7, seed: i + 11, green: true,
                ctx: $0)
        }
    }
    let left = duration - t
    if left < 0.28 { prop("floret", x: Place.plate, lift: 12 + 620 * pow(left / 0.28, 0.8)) }

    broccoliHazel(t, into: &shot)
    broccoliBenjie(t, into: &shot)

    shot.camera.zoom += punch(t, 0, 0.14) + punch(t, Cue.yuck, 0.15) + punch(t, Cue.test, 0.08)
    shot.shake =
        shake(t, 0, 34) + shake(t, Cue.yuck, 12) + shake(t, Cue.dive + 0.4, 16) + shake(t, Cue.test, 36)
        + shake(t, Cue.lastCrunch, 12) + shake(t, Cue.hidden, 10) + shake(t, Cue.plug, 40)
    for (i, at) in Cue.crunches.enumerated() { shot.shake += shake(t, at, 26 + 16 * Double(i)) }
    if t < 1 {
        for (i, x) in [196.0, 256, 314].enumerated() {
            shot.add(Dust(at: CGPoint(x: x, y: ground), age: t, seed: i + 3))
        }
    }
    crumbs(Cue.test, 0.9, seed: 5)
    for (i, at) in Cue.crunches.enumerated() { crumbs(at, 0.7 + 0.35 * Double(i), seed: i + 1) }
    crumbs(Cue.lastCrunch, 0.4, seed: 9)
    return shot
}

/// Hazel on the Dock, and her shadow. `drawBroccoliBed` has her when she is asleep.
func broccoliHazel(_ t: Double, into shot: inout Shot) {
    typealias Cue = BroccoliCue
    typealias Place = BroccoliPlace
    func hazel(_ x: Double, _ pose: Pose) { shot.add(RowCat(coat: .calico, x: x - 64, pose: pose)) }
    let walked = t - Cue.leaves - 0.4
    // The shadow comes in from the right, dims everything, then shrinks to where she sits.
    if t >= Cue.shadow && t < Cue.caught + 0.24 {
        let u = clamp01((t - Cue.shadow) / 0.45)
        let shrink = easeInOut(clamp01((t - Cue.caught) / 0.18))
        let fade = clamp01((t - Cue.caught - 0.14) / 0.1)
        let dark = easeInOut(u) * (1 - shrink)
        shot.night = 0.3 * dark
        shot.draw(.desktop) { ctx in
            // The white window would outshine her, so it goes dark with the rest.
            let window = CGRect(x: Place.bed - 84, y: Place.bedTop, width: 168, height: 56)
            ctx.addPath(CGPath(roundedRect: window, cornerWidth: 10, cornerHeight: 10, transform: nil))
            ctx.setFillColor(hexColour(0x0A1030, alpha: 0.88 * dark))
            ctx.fillPath()
        }
        shot.draw(shrink > 0 ? .front : .desktop) {
            drawBroccoliShadow(
                x: lerp(lerp(560, 236, easeOut(u)), Place.mum, shrink), scale: lerp(2.2, 1, shrink),
                alpha: 0.85 * (1 - fade), eyes: clamp01((t - Cue.notices) / 0.1) * (1 - fade), ctx: $0)
        }
    }
    if t < Cue.leaves + 0.4 || t >= Cue.caught + 0.14 {
        // Slow blinks, which are all he gets.
        let blinks = [0.95, 14.55, 15.75, 18.2, 19.35].contains { t >= $0 && t < $0 + 0.16 }
        let paw = t >= Cue.paw && t < Cue.flick + 0.25
        hazel(Place.mum, Pose(sprite: "broccoli-hazel-\(paw ? "reach" : blinks ? "blink" : "glance")"))
    } else if walked < 1.6 {
        hazel(Place.mum + 120 * walked, Pose(animation: "walk", frame: Int(walked / 0.12) % 4))
    }
}

/// Benjie, from the lick to the second helping.
func broccoliBenjie(_ t: Double, into shot: inout Shot) {
    typealias Cue = BroccoliCue
    typealias Place = BroccoliPlace
    let high = 42 * spritePixel
    func benjie(_ name: String, lift: Double = 0) {
        shot.pose = Pose(sprite: "broccoli-\(name)")
        shot.pose.lift = lift
    }
    func prop(_ name: String, x: Double, lift: Double, turn: Double = 0, _ depth: Depth) {
        shot.draw(depth) { drawBroccoliProp(name, x: x, lift: lift, turn: turn, ctx: $0) }
    }
    /// Up and over side on, then upside down as he reaches the top of the bag, and `down` into it.
    func goIn(_ at: Double, down: Double, kicking: Bool) {
        shot.catHidden = true
        let u = (t - at) / 0.32
        if u < 0.8 {
            let p = thrown(
                CGPoint(x: Place.benjie, y: 0), CGPoint(x: Place.bag + 14, y: -high - 10), u / 0.8, height: 80)
            prop("leap", x: p.x, lift: -p.y, turn: lerp(0.5, -1.35, easeIn(u / 0.8)), .front)
        } else {
            let sunk = down * easeIn(clamp01((t - at - 0.256) / 0.14))
            let kick = kicking && Int((t - at) / 0.085) % 2 == 0
            prop("dive-\(kick ? 1 : 0)", x: Place.bag + 6, lift: high - sunk, .desktop)
        }
    }
    /// Up out of the bag, and down where he was.
    func comeOut(_ at: Double, _ name: String) {
        let u = clamp01((t - at) / 0.34)
        let p = thrown(CGPoint(x: Place.bag, y: -70), CGPoint(x: Place.benjie, y: 0), u, height: 150)
        shot.catX = p.x - 64
        benjie(name, lift: max(0, (-p.y / spritePixel).rounded()))
    }

    switch t {
    case ..<Cue.turns:
        benjie(
            t < 0.3 ? "startled" : t < 0.55 ? "startled-land" : "beside", lift: t < 0.03 ? 3 : hop(t, height: 7))
    case ..<Cue.yuck:
        // Side on, his nose is where his face was.
        let tongue = t >= Cue.lick
        shot.catX = 114 + (tongue ? 10 : 0) - 64
        shot.pose = Pose(sprite: "broccoli-lick-\(tongue ? 1 : 0)")
        shot.pose.animation = "walk"
    case ..<Cue.leaves:
        let since = t - Cue.yuck
        benjie(
            since < 0.18
                ? "yuck" : since < 0.62 ? "shake-\(Int(since / 0.055) % 2 == 0 ? "left" : "right")" : "yuck")
    case ..<Cue.looks: benjie("beside")
    case ..<(Cue.dive - 0.12): shot.pose = Pose(eyes: .gaze(-1, 0))
    case ..<Cue.dive: benjie("startled-land")
    case ..<Cue.out:
        goIn(Cue.dive, down: 34, kicking: true)
        // Puffs fly out behind him.
        for i in 0..<4 {
            let u = (t - Cue.dive - 0.36 - 0.1 * Double(i)) / 0.55
            guard u >= 0, u < 1 else { continue }
            let side = i % 2 == 0 ? 1.0 : -1.0
            let p = thrown(
                CGPoint(x: Place.bag, y: -150), CGPoint(x: Place.bag + side * (150 + 14 * Double(i)), y: 30), u,
                height: 110 + 60 * hash(i + 70))
            prop("puff", x: p.x, lift: -p.y, .desktop)
        }
    case ..<(Cue.out + 0.34): comeOut(Cue.out, "hold")
    case ..<Cue.both: benjie(t < Cue.listens ? broccoliEating(t, bites: [Cue.test]) : "aside")
    case ..<(Cue.shadow + 0.2):
        let bites = Cue.crunches + [Cue.lastCrunch]
        benjie(t < bites[0] - 0.4 ? "aside" : broccoliEating(t, bites: bites))
        for at in bites {
            // The next puff, from the bag to his mouth.
            let u = (t - at + 0.34) / 0.2
            if u >= 0 && u < 1 {
                let p = thrown(CGPoint(x: Place.bag, y: 170), CGPoint(x: Place.benjie, y: 50), u, height: -46)
                prop("puff", x: p.x, lift: p.y, .front)
            }
        }
    case ..<Cue.notices: benjie("aside")
    case ..<(Cue.hop - 0.12): benjie(t < 14.45 ? "caught-aside" : "caught")
    case ..<Cue.hop: benjie("startled-land")
    case ..<Cue.plug:
        goIn(
            Cue.hop, down: 52,
            kicking: t < Cue.hidden + 0.4 || (t >= Cue.tinyCrunch && t < Cue.tinyCrunch + 0.1))
    case ..<Cue.outAgain: shot.catHidden = true
    case ..<(Cue.outAgain + 0.34): comeOut(Cue.outAgain, "greens")
    default:
        // His plate is clean. He looks up.
        benjie(duration - t > 0.5 ? "greens" : "looking-up")
        shot.add(Dust(at: CGPoint(x: Place.benjie, y: ground), age: t - Cue.outAgain - 0.34, seed: 8))
    }
}
#endif

// MARK: - Sound

#if SOUND
extension Effects {
    /// A cheese puff between the teeth: a burst of crackles over a crackly thump. `size` is 0 for tiny, up to about 1.5.
    func puffCrunch(_ at: Double, size: Double) {
        var noise = Noise(state: seed)
        var pick = Noise(state: seed ^ 0x55)
        var low = LowPass()
        var level = 0.0
        let length = 0.12 + 0.2 * size
        track.add(at: at, length: length, gain: 0.25 + 0.75 * size) { u in
            // Each crackle starts at random, fewer as it goes.
            if abs(pick.next()) > 0.992 + 0.006 * u / length { level = 1 }
            level *= 0.9965
            let body = exp(-u * 26)
            return low(noise.next(), cutoff: 2600 + 2600 * level) * (0.55 * level + 0.9 * body)
                * release(u, length, 0.05)
        }
        guard size > 0.3 else { return }
        track.add(
            at: at, length: 0.45, gain: 0.55 * size,
            glide(from: 120, to: 34, over: 0.25) >>> { $0 * exp(-$1 * 8) * min(1, $1 * 400) })
    }
    /// A foil bag being moved about.
    func rustle(_ at: Double, length: Double, gain: Double) {
        var noise = Noise(state: seed)
        var pick = Noise(state: seed ^ 0x99)
        var low = LowPass()
        var body = LowPass()
        var level = 0.0
        track.add(at: at, length: length, gain: gain) { u in
            if abs(pick.next()) > 0.9975 { level = 0.4 + 0.6 * abs(pick.next()) }
            level *= 0.9985
            let n = noise.next()
            return (low(n, cutoff: 7500) - body(n, cutoff: 1800)) * level * sin(.pi * min(1, u / length))
        }
    }

    func broccoli() {
        typealias Cue = BroccoliCue
        thud(0, gain: 1.2)
        alertBonk(0, 72, gain: 0.35)
        for (i, at) in [0.27, 0.49].enumerated() { alertBonk(at, 79, gain: 0.12 / Double(i + 1)) }
        pop(0.02, 0.7)
        slurp(Cue.lick, length: 0.26, gain: 0.9)
        pop(Cue.yuck, 0.45)
        for i in 0..<8 { tick(Cue.yuck + 0.18 + Double(i) * 0.055, gain: 0.3) }
        for i in 0..<9 { tick(Cue.leaves + 0.4 + Double(i) * 0.12, gain: 0.12 * (1 - Double(i) / 12)) }
        pop(Cue.looks, 0.3)
        sparkle(Cue.glows)
        whoosh(Cue.dive, length: 0.3, gain: 0.5)
        thud(Cue.dive + 0.4, gain: 0.7)
        rustle(Cue.dive + 0.3, length: 0.5, gain: 1.5)
        pop(Cue.out, 0.9)
        whoosh(Cue.out, length: 0.3, gain: 0.35)
        thud(Cue.out + 0.34, gain: 0.25)
        puffCrunch(Cue.test, size: 0.9)
        for (i, at) in Cue.crunches.enumerated() {
            puffCrunch(at, size: 0.85 + 0.25 * Double(i))
            swipe(at - 0.34, gain: 0.25)
            // She comes down again.
            thud(at + 0.3, gain: 0.12 + 0.08 * Double(i))
        }
        alertBonk(Cue.eyeOpens, 88, gain: 0.35)
        puffCrunch(Cue.lastCrunch, size: 0.4)
        // Her shadow.
        track.add(
            at: Cue.shadow, length: Cue.caught - Cue.shadow, gain: 0.5,
            glide(from: 38, to: 62, over: 0.8) >>> { $0 * min(1, $1 * 2.5) * release($1, 0.8, 0.01) })
        // It shrinks to her.
        swipe(Cue.caught, gain: 0.6)
        pop(Cue.caught + 0.16, 0.5)
        whoosh(Cue.hop, length: 0.3, gain: 0.5)
        thud(Cue.hidden, gain: 0.35)
        rustle(Cue.hidden - 0.1, length: 0.3, gain: 1.3)
        puffCrunch(Cue.tinyCrunch, size: 0.12)
        tick(Cue.paw, gain: 0.4)
        alertBonk(Cue.flick, 84, gain: 0.35)
        whoosh(Cue.flick, length: 0.55, gain: 0.7)
        thud(Cue.plug, gain: 1.2)
        rustle(Cue.plug, length: 0.2, gain: 1.3)
        // Wetter than a puff.
        for at in Cue.greens {
            puffCrunch(at, size: 0.7)
            slurp(at + 0.03, length: 0.12, gain: 0.5)
        }
        for i in 0..<6 { tick(Cue.shudder + Double(i) * 0.055, gain: 0.3) }
        rustle(Cue.shudder, length: 0.3, gain: 1.3)
        pop(Cue.outAgain, 0.7)
        whoosh(Cue.outAgain, length: 0.3, gain: 0.35)
        thud(Cue.outAgain + 0.34, gain: 0.25)
        // The next one whistling down to frame 0.
        track.add(
            at: 19.4, length: 0.6, gain: 0.14,
            glide(from: 1700, to: 420, over: 0.6) >>> { $0 * min(1, $1 * 12) * release($1, 0.6, 0.02) })
    }
}

/// The theme, muffled once she wakes, stopped dead when he is caught, and back with her paw.
func broccoliMusic(_ parts: Set<Part>) -> Track {
    typealias Cue = BroccoliCue
    let track = music(parts)
    let fade = 0.012
    var low = LowPass()
    for i in 0..<track.samples.count {
        let t = Double(i) / sampleRate
        let muffled = low(Double(track.samples[i]), cutoff: 260)
        if t >= Cue.muffled && t < Cue.caught { track.samples[i] = Float(muffled * 0.9) }
        let open = max(clamp01((Cue.caught - t) / fade), clamp01((t - Cue.flick) / fade))
        track.samples[i] *= Float(open)
    }
    return track
}
#endif
