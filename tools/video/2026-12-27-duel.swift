// The duel video, made 2026-12-27: the play fight video, remade as a kung fu film. The calico slaps ginger off the
// router, the one warm spot on the Dock, and they duel for it by moonlight. She floats over his head and knocks him
// into the Trash, he climbs out, they charge, and their paws meet on the drop with a shockwave that makes the Dock's
// icons jump. Then it smash cuts to what is really on the screen: 2 tiny cats, one soft pat, and someone at work.
// Ginger sits on the router, and her paw lifts into frame 0's slap.
//
// The work window comes from 2026-12-08-playfight.swift, and the letterbox bars from 2026-12-20-hunt.swift.

import Foundation

#if PICTURE
import CoreGraphics
#endif

/// The calico and ginger duel for the warm spot, then the truth.
struct DuelVideo: Video {
    let name = "duel"
    #if PICTURE
    func scene(_ t: Double) -> Shot { duelScene(t) }
    var captions: [(Double, String)] { duelCaptions }
    var pixelCaptions: PixelCaptions? {
        PixelCaptions(duelCaptions, hits: DuelCue.hits.map { ($0, $0 == DuelCue.slam) }, pulseFrom: DuelCue.sits)
    }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.duel() }
    func musicParts(_ parts: Set<Part>) -> Track { duelMusic(parts) }
    #endif
}

/// Every moment the picture and the sound share.
enum DuelCue {
    /// The cold open's slaps, hers first, each in a new framing.
    static let slaps = [0.0, 0.5, 1.0, 1.5]
    /// The whole Dock, and the moment the light goes and leaves the moon and the router.
    static let wide = 2.0
    static let dark = 2.25
    static let crouch = 3.25
    /// The exchange: her blow, his, then both at once.
    static let exchange = 4.0
    static let blows = [4.0, 4.5, 5.0]
    /// She springs over him. He swats the air under her.
    static let over = 5.5
    static let takeOff = 5.6
    static let miss = 5.8
    static let landing = 6.5
    /// He looks the wrong way, then turns round too late.
    static let raise = 6.95
    static let turns = 7.1
    static let blow = 7.5
    static let flight = 7.62
    /// The first payoff: he lands in the Trash.
    static let slam = 8.0
    static let peek = 8.6
    static let rises = 9.0
    /// The charge: a cut each time, faster and faster, him and her in turn.
    static let charge = 10.0
    static let cuts = [10.0, 11.0, 11.5, 12.0, 12.25, 12.5, 12.75]
    static let hush = Music.breakdown
    /// The drop: their paws meet. An impact frame, then the shockwave.
    static let clash = Music.drop
    static let impactEnds = 14.07
    static let shockwave = 14.25
    /// They lose their poses and tumble, and the wave gets to the Dock.
    static let thrown = 14.6
    static let icons = 14.7
    /// The smash cut to the real desktop.
    static let reality = 16.0
    static let glance = 17.0
    /// He sits on the router, she shuffles off, and the camera pushes in to frame 0's framing.
    static let sits = 18.0
    static let sat = 18.4
    static let filmBack = 19.4

    static let hits = slaps + blows + [blow, slam, clash]
}

#if PICTURE

// MARK: - Places

/// The router: its left edge and its middle.
let duelRouterX = 110.0
let duelRouterMiddle = CGPoint(x: 150, y: 735)
/// How high the top of its case is, in sprite pixels.
let duelRouterTop = 6.0

/// The left edge of each cat's frame when they trade slaps over the router, and when he sits on it.
let duelGingerSpot = 44.0
let duelCalicoSpot = 136.0
let duelGingerOnRouter = 86.0
let duelCalicoAside = 172.0
/// Where she lands behind him, and where he is when she hits him.
let duelCalicoBehind = -24.0
let duelGingerTurned = 70.0
/// Over the Trash.
let duelTrashX = 201.0

func duelCamera(_ x: Double, _ zoom: Double, feet: Double = 1350) -> Camera {
    Camera(x: x, zoom: zoom, feet: feet, below: 170)
}

/// Frame 0's framing, which the ending pushes in to.
let duelFrame0 = duelCamera(178, 2.0, feet: 1400)
/// The whole Dock, from the dark wide shot and the real desktop.
let duelWide = duelCamera(236, 1)

// MARK: - Grades

let duelGold = Grade(gain: (1.1, 0.98, 0.86), lift: (0.03, 0.012, 0.02), saturation: 1.08, contrast: 1.1)
let duelMoonlight = Grade(gain: (0.94, 0.99, 1.1), lift: (0, 0.005, 0.03), saturation: 0.95, contrast: 1.12)
let duelHushed = Grade(gain: (0.98, 1, 1.05), lift: (0, 0, 0.01), saturation: 0.12, contrast: 1.25)
let duelBlast = Grade(gain: (1.12, 1.02, 0.86), lift: (0.02, 0.01, 0.01), saturation: 1.25, contrast: 1.12)

let duelNightColour = CGColor(srgbRed: 0.03, green: 0.06, blue: 0.2, alpha: 1)

/// How dark the desktop is through the night.
let duelNight = 0.66

// MARK: - The cats

/// A cat that can be darkened by the night, lit by a warm light, cut off below the Dock's top edge, or spun.
struct DuelCat: Layer {
    let coat: Coat
    var x: Double
    var pose: Pose
    /// How much of the night falls on it: 1 is a silhouette.
    var shade = 0.0
    var warm = 0.0
    var light = duelRouterMiddle
    var clipped = false
    var spin = 0.0
    var depth: Depth { .cats }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let everywhere = CGRect(x: -600, y: -600, width: 2200, height: 2200)
        ctx.saveGState()
        if clipped { ctx.clip(to: CGRect(x: -600, y: -600, width: 2200, height: ground + 600)) }
        if spin != 0 {
            let middle = CGPoint(x: x + 64, y: ground - 60 - pose.lift * spritePixel)
            ctx.translateBy(x: middle.x, y: middle.y)
            ctx.rotate(by: spin)
            ctx.translateBy(x: -middle.x, y: -middle.y)
        }
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        drawCat(coat: coat, catX: x, pose: pose, t: t, ctx: ctx)
        ctx.setBlendMode(.sourceAtop)
        if shade > 0 {
            ctx.setFillColor(duelNightColour.copy(alpha: shade)!)
            ctx.fill(everywhere)
        }
        if warm > 0 { drawDuelLight(at: light, radius: 150, strength: warm, ctx: ctx) }
        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }
}

/// A warm light falling off to nothing at `radius`.
func drawDuelLight(at centre: CGPoint, radius: Double, strength: Double, ctx: CGContext) {
    let gradient = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [
            CGColor(srgbRed: 1, green: 0.76, blue: 0.36, alpha: strength),
            CGColor(srgbRed: 1, green: 0.55, blue: 0.2, alpha: strength * 0.4),
            CGColor(srgbRed: 1, green: 0.45, blue: 0.15, alpha: 0),
        ] as CFArray, locations: [0, 0.45, 1])!
    ctx.drawRadialGradient(
        gradient, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: radius, options: [])
}

/// The app's swat with the paw landing on each hit. The strike holds for a tenth of a second, as a hit stop.
func duelSwat(_ t: Double, _ hits: [Double], right: Bool) -> Pose? {
    let lunge = [-1, -1, 2, 2, 0]
    for hit in hits.reversed() {
        let since = t - hit
        let clip = (since < 0 ? since : max(0, since - 0.1)) + swatHitsAfter + 0.001
        if let frame = clipFrame(swatClip.0, swatClip.1, clip) {
            return Pose(
                animation: right ? "swat-right" : "swat-left", frame: frame, offsetX: lunge[frame] * (right ? 1 : -1))
        }
    }
    return nil
}

/// A cat rocked back by a hit, wide-eyed, for a moment after it lands. `push` is which way it was knocked. Shut eyes
/// are lost where the fur meets the muzzle, which leaves a blank face.
func duelRocked(_ t: Double, _ hits: [Double], push: Int) -> Pose? {
    guard let hit = hits.last(where: { t >= $0 && t < $0 + 0.24 }) else { return nil }
    return Pose(eyes: .named("hunting"), offsetX: t - hit < 0.12 ? 2 * push : push)
}

/// Ginger with his ears flat back.
func duelFlatEars(_ eyes: Eyes, lift: Double) -> Pose {
    Pose(eyes: eyes, lift: lift, sprite: "cat-ginger-flat-sit-0")
}

// MARK: - The set

/// A square of pixel art on the desktop, on a grid of sprite pixels.
func fillDuelPixel(_ x: Double, _ y: Double, size: Double = spritePixel, ctx: CGContext) {
    let snap = { (v: Double) in (v / spritePixel).rounded() * spritePixel }
    ctx.fill(CGRect(x: snap(x), y: snap(y), width: size, height: size))
}

/// A pixel moon with a halo. `middle` is on the desktop.
func drawDuelMoon(at middle: CGPoint, radius: Double, ctx: CGContext) {
    let halo = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [
            CGColor(srgbRed: 0.7, green: 0.82, blue: 1, alpha: 0.45),
            CGColor(srgbRed: 0.6, green: 0.75, blue: 1, alpha: 0),
        ] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(
        halo, startCenter: middle, startRadius: radius * 0.9, endCenter: middle, endRadius: radius * 1.7, options: [])
    // Craters, as a share of the radius: x, y and size.
    let craters = [
        (-0.38, -0.3, 0.24), (0.28, -0.46, 0.15), (0.36, 0.2, 0.27), (-0.2, 0.42, 0.19), (-0.62, 0.18, 0.11),
        (0.04, -0.04, 0.1), (0.66, -0.16, 0.1), (0.1, 0.72, 0.1),
    ]
    let cells = Int((radius / spritePixel).rounded())
    let colours = [CGMutablePath(), CGMutablePath(), CGMutablePath()]
    for row in -cells...cells {
        for column in -cells...cells {
            let x = Double(column) / Double(cells)
            let y = Double(row) / Double(cells)
            let r = hypot(x, y)
            guard r <= 1 else { continue }
            let inCrater = craters.contains { hypot(x - $0.0, y - $0.1) < $0.2 }
            let rim = hypot(x + 0.16, y + 0.16) > 0.96
            colours[rim ? 2 : inCrater ? 1 : 0].addRect(
                CGRect(
                    x: middle.x + (Double(column) - 0.5) * spritePixel, y: middle.y + (Double(row) - 0.5) * spritePixel,
                    width: spritePixel, height: spritePixel))
        }
    }
    let shades = [(0.88, 0.92, 0.98), (0.74, 0.8, 0.92), (0.64, 0.71, 0.87)]
    for (path, shade) in zip(colours, shades) {
        ctx.setFillColor(CGColor(srgbRed: shade.0, green: shade.1, blue: shade.2, alpha: 1))
        ctx.addPath(path)
        ctx.fillPath()
    }
}

/// The router, with its lights blinking, or red while a cat is sitting on it.
func drawDuelRouter(_ t: Double, satOn: Bool, lift: Double, ctx: CGContext) {
    let frame = satOn ? 2 : Int((t * 6).rounded(.down)) % 2
    drawSprite("duel-router-\(frame)", x: duelRouterX, y: ground - 12 * spritePixel - lift, ctx: ctx)
}

/// Wavy lines of heat rising off the router.
func drawDuelHeat(_ t: Double, ctx: CGContext) {
    for column in 0..<3 {
        for step in 0..<9 {
            let rise = (t * 26 + Double(step) * 8).truncatingRemainder(dividingBy: 72)
            let x = duelRouterMiddle.x - 24 + Double(column) * 24 + 5 * sin(rise * 0.13 + Double(column) * 2)
            ctx.setFillColor(CGColor(srgbRed: 1, green: 0.72, blue: 0.35, alpha: 0.8 * sin(.pi * rise / 72)))
            fillDuelPixel(x - 2, ground - 34 - rise, ctx: ctx)
        }
    }
}

/// Blossom on the wind, right to left. `clock` runs slower in slow motion, and `blast` blows it out from the clash.
func drawDuelPetals(_ clock: Double, blast: Double = 0, ctx: CGContext) {
    for i in 0..<34 {
        let speed = 38 + 50 * hash(i * 7)
        let span = 620.0
        let across = (hash(i * 13) * span + clock * speed).truncatingRemainder(dividingBy: span)
        var x = 540 - across
        var y = (hash(i * 29) * 860 + clock * speed * 0.45).truncatingRemainder(dividingBy: 860) - 20
        x += 8 * sin(clock * 2 + Double(i))
        if blast > 0 {
            let away = CGPoint(x: x - 236, y: y - 500)
            let distance = max(30, hypot(away.x, away.y))
            x += away.x / distance * 260 * blast
            y += away.y / distance * 260 * blast
        }
        ctx.setFillColor(
            i % 3 == 0
                ? CGColor(srgbRed: 1, green: 0.86, blue: 0.9, alpha: 0.95)
                : CGColor(srgbRed: 0.97, green: 0.63, blue: 0.72, alpha: 0.95))
        fillDuelPixel(x, y, ctx: ctx)
        // Each petal turns as it falls: 2 pixels side by side, then one over the other.
        if sin(clock * 5 + Double(i) * 2) > 0 {
            fillDuelPixel(x + 4, y, ctx: ctx)
        } else {
            fillDuelPixel(x, y + 4, ctx: ctx)
        }
    }
}

/// A starburst of pixels where a blow lands.
func drawDuelSpark(at point: CGPoint, age: Double, size: Double, ctx: CGContext) {
    guard age >= 0 && age < 0.2 else { return }
    let u = easeOut(age / 0.2)
    for ray in 0..<10 {
        let angle = Double(ray) / 10 * 2 * .pi + 0.3
        let reach = size * (ray % 2 == 0 ? 1 : 0.62)
        for step in 0..<7 {
            let along = Double(step) / 6
            guard along >= u * 0.8 else { continue }
            let r = reach * (0.25 + 0.75 * along) * (0.6 + 0.5 * u)
            ctx.setFillColor(
                step < 4 ? CGColor(gray: 1, alpha: 1) : CGColor(srgbRed: 1, green: 0.82, blue: 0.35, alpha: 1))
            fillDuelPixel(point.x + cos(angle) * r, point.y + sin(angle) * r, ctx: ctx)
        }
    }
}

/// White streaks past a runner, going the other way.
func drawDuelStreaks(_ t: Double, runs: Double, ctx: CGContext) {
    ctx.setFillColor(CGColor(srgbRed: 0.8, green: 0.88, blue: 1, alpha: 0.5))
    for i in 0..<16 {
        let length = 40 + 90 * hash(i * 3)
        let travel = (t * (620 + 300 * hash(i * 5)) + hash(i * 11) * 700).truncatingRemainder(dividingBy: 700)
        let x = runs > 0 ? 560 - travel : travel - 120
        ctx.fill(CGRect(x: x, y: ground - 12 - hash(i * 17) * 330, width: length, height: i % 3 == 0 ? 4 : 2))
    }
}

// MARK: - The Dock's icons

/// The Dock's 4 icons in desktop.webp, in screen points: Xcode, Music, Messages and the Trash.
let duelIcons = [
    CGRect(x: 11, y: 770, width: 52, height: 52), CGRect(x: 77, y: 770, width: 52, height: 52),
    CGRect(x: 143, y: 770, width: 52, height: 52), CGRect(x: 239, y: 767, width: 52, height: 57),
]

func duelDesktopCrop(_ rect: CGRect) -> CGImage {
    desktop.cropping(
        to: CGRect(
            x: rect.minX * pixelsPerPoint, y: rect.minY * pixelsPerPoint, width: rect.width * pixelsPerPoint,
            height: rect.height * pixelsPerPoint))!
}

let duelIconImages = duelIcons.map(duelDesktopCrop)
/// Bare glass from between 2 icons, to cover an icon's place while it is in the air.
let duelGlass = duelIcons.map { duelDesktopCrop(CGRect(x: 67, y: $0.minY, width: 6, height: $0.height)) }

/// The outline of an icon, so none of the glass round it moves with it. The Trash is a bin, wider at the top.
func duelIconPath(_ i: Int) -> CGPath {
    let r = duelIcons[i]
    guard i == 3 else {
        return CGPath(roundedRect: r.insetBy(dx: 1, dy: 1), cornerWidth: 11, cornerHeight: 11, transform: nil)
    }
    let bin = CGMutablePath()
    bin.addLines(between: [
        CGPoint(x: r.minX + 2, y: r.minY + 6), CGPoint(x: r.minX + 10, y: r.minY + 1),
        CGPoint(x: r.maxX - 6, y: r.minY + 1), CGPoint(x: r.maxX - 3, y: r.minY + 6),
        CGPoint(x: r.maxX - 8, y: r.maxY - 4), CGPoint(x: r.minX + 9, y: r.maxY - 4),
    ])
    bin.closeSubpath()
    return bin
}

/// Draws the icons that are off their places: how high each is, in points, and how far it is tipped.
func drawDuelIcons(_ moved: [(icon: Int, lift: Double, tilt: Double)], ctx: CGContext) {
    for (i, _, _) in moved { drawImage(duelGlass[i], in: duelIcons[i], ctx: ctx) }
    for (i, lift, tilt) in moved {
        let r = duelIcons[i]
        ctx.saveGState()
        ctx.translateBy(x: r.midX, y: r.maxY - lift)
        ctx.rotate(by: tilt)
        ctx.translateBy(x: -r.midX, y: -r.maxY)
        ctx.addPath(duelIconPath(i))
        ctx.clip()
        ctx.interpolationQuality = .high
        drawImage(duelIconImages[i], in: r, ctx: ctx)
        ctx.restoreGState()
    }
}

/// The Trash rattling after he lands in it.
func duelTrashRattle(_ t: Double) -> [(icon: Int, lift: Double, tilt: Double)] {
    let since = t - DuelCue.slam
    guard since >= 0 && since < 1 else { return [] }
    return [(3, bounce(since, size: 16, decay: 5, speed: 14), wobble(since, size: 0.4, decay: 4, speed: 26))]
}

/// Paper thrown up out of the Trash, back down past the Dock's edge.
func drawDuelPaper(_ t: Double, ctx: CGContext) {
    let since = t - DuelCue.slam
    guard since >= 0 && since < 1.4 else { return }
    for i in 0..<9 {
        let x = 265 + (hash(i * 19 + 2) - 0.5) * 260 * since
        let y = 760 - (260 + 190 * hash(i * 23)) * since + 430 * since * since
        ctx.saveGState()
        ctx.clip(to: CGRect(x: -200, y: -200, width: 1200, height: ground + 200))
        drawSprite("duel-paper", x: x - 16, y: y - 14, scale: i % 2 == 0 ? 0.75 : 0.5, ctx: ctx)
        ctx.restoreGState()
    }
}

// MARK: - Building a shot

/// The night set: the Dock's icons, the dark, the moon, the router's glow, the cats and the router in front of them.
struct DuelSet {
    var camera: Camera
    var night = duelNight
    var moon: (middle: CGPoint, radius: Double)? = nil
    var glow = 0.6
    var router = true
    var routerLift = 0.0
    var satOn = false
    var icons: [(icon: Int, lift: Double, tilt: Double)] = []
    /// Back to front.
    var cats: [DuelCat] = []

    func shot(_ t: Double) -> Shot {
        var shot = Shot()
        shot.catHidden = true
        shot.camera = camera
        let set = self
        shot.draw(.desktop) { ctx in
            drawDuelIcons(set.icons, ctx: ctx)
            if set.night > 0 {
                ctx.setFillColor(duelNightColour.copy(alpha: set.night)!)
                ctx.fill(CGRect(x: -600, y: -600, width: 2200, height: 2200))
            }
            if let moon = set.moon { drawDuelMoon(at: moon.middle, radius: moon.radius, ctx: ctx) }
            if set.router && set.glow > 0 {
                let pulse = 1 + 0.08 * sin(t * 2 * .pi)
                drawDuelLight(at: duelRouterMiddle, radius: 165 * pulse, strength: set.glow, ctx: ctx)
                drawDuelHeat(t, ctx: ctx)
            }
        }
        for cat in cats { shot.add(cat) }
        if router {
            shot.draw(.cats) { ctx in drawDuelRouter(t, satOn: set.satOn, lift: set.routerLift, ctx: ctx) }
        }
        return shot
    }
}

/// Puts the wallpaper behind a shot through a long lens: `middle` of the wallpaper in the middle of the frame, at
/// `zoom` over the whole of it. Set the shot's camera first.
func duelBackdrop(_ look: inout Look, _ shot: Shot, t: Double, middle: CGPoint, zoom: Double) {
    let view = cameraView(shot, t: t, screen: screen).centre
    look.backgroundZoom = zoom / shot.camera.zoom
    look.backgroundShift = CGPoint(x: middle.x - view.x, y: middle.y - view.y)
}

/// The mountains across the lake, low behind the Dock.
let duelMountains = CGPoint(x: 300, y: 215)

let duelBarSize = 150.0

/// A snap zoom: into a framing from a little wider, over about a tenth of a second.
func duelSnap(_ t: Double, _ cut: Double) -> Double { t >= cut ? 1 - 0.22 * exp(-(t - cut) * 22) : 1 }

// MARK: - 0 to 2 s, the cold open

/// She slaps him off the router, and they trade 3 more. A new framing for each.
func duelColdOpen(_ t: Double) -> Shot {
    let cue = DuelCue.self
    let cut = cue.slaps.last { $0 <= t } ?? 0
    // He is knocked off the router to the left, and she steps in after him.
    let off = easeOut(clamp01((t - 0.1) / 0.24))
    let gingerX = lerp(duelGingerOnRouter, duelGingerSpot, off)
    let calicoX = lerp(duelCalicoAside, duelCalicoSpot, easeInOut(clamp01((t - 0.18) / 0.28)))
    var ginger =
        duelSwat(t, [0.5, 1.5], right: true) ?? duelRocked(t, [0, 1.0], push: -1) ?? Pose(eyes: .gaze(1, 0))
    ginger.lift = duelRouterTop * (1 - off) + 5 * sin(.pi * off)
    let calico = duelSwat(t, [0, 1.0], right: false) ?? duelRocked(t, [0.5, 1.5], push: 1) ?? Pose(eyes: .gaze(-1, 0))

    let framings = [
        0.0: duelFrame0, 0.5: duelCamera(192, 3.3, feet: 1440), 1.0: duelCamera(150, 1.6, feet: 1330),
        1.5: duelCamera(142, 2.6, feet: 1450),
    ]
    var camera = framings[cut]!
    if cut > 0 { camera.zoom *= duelSnap(t, cut) }
    camera.zoom *= 1 + punch(t, cut, 0.07)

    let hers = DuelCat(coat: .calico, x: calicoX, pose: calico, warm: 0.3)
    let his = DuelCat(coat: .ginger, x: gingerX, pose: ginger, warm: 0.3)
    let sheHits = cut == 0 || cut == 1
    var shot = DuelSet(camera: camera, night: 0, satOn: t < 0.1, cats: sheHits ? [his, hers] : [hers, his]).shot(t)
    let contact = cut == 0 ? CGPoint(x: 170, y: 668) : CGPoint(x: sheHits ? 140 : 168, y: 694)
    shot.draw(.front) { ctx in drawDuelSpark(at: contact, age: t - cut, size: 46, ctx: ctx) }
    if t >= 0.34 { shot.add(Dust(at: CGPoint(x: duelGingerSpot + 60, y: ground), age: t - 0.34, seed: 4)) }
    shot.shake = shake(t, cut, 20)
    shot.look = Look(grade: duelGold, backgroundBlur: 6, bloom: 0.3)
    shot.add(HuntBars(size: duelBarSize))
    return shot
}

// MARK: - 2 to 4 s, the wide

/// Both of them tiny at either end of the Dock. The light goes, and leaves the moon and the one warm spot.
func duelWideShot(_ t: Double) -> Shot {
    let cue = DuelCue.self
    let dark = clamp01((t - cue.dark) / 0.06)
    func pose(_ gaze: Int, _ offset: Double) -> Pose {
        guard t >= cue.crouch + offset else { return Pose(frame: Int(t / 0.5) % 2, eyes: .gaze(gaze, 0)) }
        return Pose(animation: "crouch", frame: Int((t - cue.crouch) / 0.125) % 2)
    }
    var camera = duelWide
    camera.zoom = ramp(t, cue.wide, cue.exchange, 1, 1.05)
    let cats = [
        DuelCat(coat: .ginger, x: -4, pose: pose(1, 0.25), shade: 0.45 * dark, warm: 0.4 * dark),
        DuelCat(coat: .calico, x: 178, pose: pose(-1, 0), shade: 0.45 * dark, warm: 0.4 * dark),
    ]
    var shot = DuelSet(
        camera: camera, night: duelNight * dark, moon: dark > 0 ? (CGPoint(x: 236, y: 388), 126) : nil,
        glow: lerp(0.3, 0.75, dark), cats: cats
    ).shot(t)
    if dark > 0 { shot.draw(.front) { ctx in drawDuelPetals(t, ctx: ctx) } }
    var look = Look(grade: Grade.mix(duelGold, duelMoonlight, dark), backgroundBlur: 2, bloom: 0.35)
    duelBackdrop(&look, shot, t: t, middle: CGPoint(x: 300 + (t - cue.wide) * 5, y: 211), zoom: 2)
    shot.look = look
    shot.add(HuntBars(size: duelBarSize))
    return shot
}

// MARK: - 4 to 8 s, the fight

/// Finishes a shot of the fight: petals, the look, the mountains behind and the bars.
func duelByMoonlight(_ shot: Shot, t: Double, clock: Double? = nil, mountains: CGPoint, zoom: Double, blur: Double = 7)
    -> Shot
{
    var shot = shot
    shot.draw(.front) { ctx in drawDuelPetals(clock ?? t, ctx: ctx) }
    var look = Look(grade: duelMoonlight, backgroundBlur: blur, bloom: 0.35)
    duelBackdrop(&look, shot, t: t, middle: mountains, zoom: zoom)
    shot.look = look
    shot.add(HuntBars(size: duelBarSize))
    return shot
}

/// 4 to 5.5 s. Her blow, his, then both at once. The camera swings to whoever is hit.
func duelExchange(_ t: Double) -> Shot {
    let cue = DuelCue.self
    let apart = ramp(t, 4.7, 4.88, 0, 1)
    let gingerX = lerp(duelGingerSpot, 26, apart)
    let calicoX = lerp(duelCalicoSpot, 154, apart)
    let ginger = duelSwat(t, [4.5, 5.0], right: true) ?? duelRocked(t, [4.0], push: -1) ?? Pose(eyes: .gaze(1, 0))
    let calico = duelSwat(t, [4.0, 5.0], right: false) ?? duelRocked(t, [4.5], push: 1) ?? Pose(eyes: .gaze(-1, 0))
    let x = keyframes(t, [(4.0, 146), (4.2, 132), (4.42, 132), (4.65, 172), (4.9, 160), (5.1, 150), (5.5, 150)])
    let hit = cue.blows.last { $0 <= t } ?? cue.exchange
    var camera = duelCamera(x, keyframes(t, [(4.0, 1.75), (4.95, 1.95), (5.5, 2.15)]))
    camera.zoom *= 1 + punch(t, hit, hit == 5 ? 0.14 : 0.08)
    let hers = DuelCat(coat: .calico, x: calicoX, pose: calico, shade: 0.3, warm: 0.4)
    let his = DuelCat(coat: .ginger, x: gingerX, pose: ginger, shade: 0.3, warm: 0.4)
    var shot = DuelSet(camera: camera, cats: hit == 4.5 ? [hers, his] : [his, hers]).shot(t)
    let contact = CGPoint(x: hit == 4 ? 140 : hit == 4.5 ? 168 : 153, y: 694)
    shot.draw(.front) { ctx in drawDuelSpark(at: contact, age: t - hit, size: hit == 5 ? 64 : 44, ctx: ctx) }
    shot.shake = shake(t, hit, hit == 5 ? 24 : 16)
    return duelByMoonlight(
        shot, t: t, mountains: CGPoint(x: 300 + (x - 150) * 0.6, y: duelMountains.y), zoom: camera.zoom * 1.6)
}

/// 5.5 to 6.5 s. She floats over him, across the moon, and lands behind him. He swats the air.
func duelOver(_ t: Double) -> Shot {
    let cue = DuelCue.self
    let u = clamp01((t - cue.takeOff) / (cue.landing - cue.takeOff))
    // Quick off the ground, slow across the top, quick down.
    let along = u + 0.1 * sin(2 * .pi * u)
    let height = sin(.pi * along)
    let calico: Pose =
        u <= 0
        ? Pose(animation: "crouch") : Pose(animation: "leap", flipped: true, lift: (46 * height).rounded())
    var ginger = duelSwat(t, [cue.miss], right: true)
    if ginger == nil { ginger = Pose(eyes: t < cue.miss ? .gaze(1, 0) : t < 6.3 ? .gaze(0, -1) : .gaze(1, 0)) }
    let gingerX = lerp(26, duelGingerTurned, easeInOut(clamp01((t - cue.over) / 0.25)))
    let camera = duelCamera(192, 1.24, feet: 1350 + 80 * height)
    var shot = DuelSet(
        camera: camera, moon: (CGPoint(x: 132, y: 500), 104),
        cats: [
            DuelCat(coat: .ginger, x: gingerX, pose: ginger!, shade: 0.35, warm: 0.4),
            DuelCat(coat: .calico, x: lerp(154, duelCalicoBehind, along), pose: calico, shade: 0.35 + 0.35 * height),
        ]
    ).shot(t)
    if t >= cue.takeOff { shot.add(Dust(at: CGPoint(x: 220, y: ground), age: t - cue.takeOff, seed: 6)) }
    // The petals slow with her.
    return duelByMoonlight(
        shot, t: t, clock: 5.5 + (t - 5.5) * 0.5, mountains: CGPoint(x: 290, y: 200 - 10 * height), zoom: 2.2, blur: 3)
}

/// 6.5 to 7.5 s. Close on both. He is looking the wrong way, and she raises her paw. He turns round.
func duelBehindYou(_ t: Double) -> Shot {
    let cue = DuelCue.self
    let calico: Pose =
        t < 6.7
        ? Pose(animation: "crouch", frame: 0)
        : t < cue.raise ? Pose(eyes: .gaze(1, 0)) : Pose(animation: "swat-right", frame: 1, offsetX: -1)
    let ginger: Pose =
        t < cue.turns
        ? Pose(eyes: .gaze(1, 0))
        : t < 7.25 ? Pose(eyes: .gaze(-1, 0)) : Pose(eyes: .named("hunting"), offsetX: Int(t * 30) % 2)
    var shot = DuelSet(
        camera: duelCamera(112, ramp(t, cue.landing, cue.blow, 2.25, 2.6), feet: 1440),
        cats: [
            DuelCat(coat: .ginger, x: duelGingerTurned, pose: ginger, shade: 0.25, warm: 0.45),
            DuelCat(coat: .calico, x: duelCalicoBehind, pose: calico, shade: 0.4, warm: 0.3),
        ]
    ).shot(t)
    shot.add(Dust(at: CGPoint(x: duelCalicoBehind + 60, y: ground), age: t - cue.landing, seed: 9))
    return duelByMoonlight(shot, t: t, mountains: CGPoint(x: 260, y: 220), zoom: 3.6)
}

/// 7.5 to 9 s. The blow. He flies along the Dock and into the Trash, and the camera stops dead with him.
func duelIntoTrash(_ t: Double) -> Shot {
    let cue = DuelCue.self
    let u = pow(clamp01((t - cue.flight) / (cue.slam - cue.flight)), 1.4)
    var ginger = DuelCat(
        coat: .ginger, x: duelGingerTurned, pose: Pose(eyes: .named("hunting"), offsetX: 2), shade: 0.2, warm: 0.3,
        clipped: true)
    if t >= cue.flight {
        ginger.x = lerp(duelGingerTurned, duelTrashX, u)
        ginger.pose = Pose(animation: "fall", eyes: .named("hunting"), lift: 150 * u * (1 - u) - 34 * u * u)
        ginger.spin = 2 * .pi * u
    }
    if t >= cue.slam {
        ginger.x = duelTrashX
        ginger.spin = 0
        ginger.pose = duelFlatEars(.named("closed"), lift: ramp(t, cue.peek, cue.peek + 0.18, -32, -13, easeOut))
    }
    let calico = duelSwat(t, [cue.blow], right: true) ?? Pose(eyes: .gaze(1, 0))
    var camera = duelCamera(lerp(150, 262, u), 1.6)
    camera.zoom *= 1 + punch(t, cue.blow, 0.16) + punch(t, cue.slam, 0.1)
    var cats = [DuelCat(coat: .calico, x: duelCalicoBehind, pose: calico, shade: 0.35, warm: 0.3)]
    if t < cue.slam || t >= cue.peek { cats.insert(ginger, at: 0) }
    var shot = DuelSet(camera: camera, icons: duelTrashRattle(t), cats: cats).shot(t)
    shot.draw(.front) { ctx in
        drawDuelSpark(at: CGPoint(x: 104, y: 694), age: t - cue.blow, size: 72, ctx: ctx)
        drawDuelPaper(t, ctx: ctx)
        if t >= cue.peek { drawDuelHat(lift: ginger.pose.lift, ctx: ctx) }
    }
    if t >= cue.slam {
        for seed in 0..<3 {
            shot.add(Dust(at: CGPoint(x: 245 + Double(seed) * 20, y: ground), age: t - cue.slam, seed: 11 + seed))
        }
    }
    shot.shake = shake(t, cue.blow, 22) + shake(t, cue.slam, 36)
    return duelByMoonlight(
        shot, t: t, mountains: CGPoint(x: 260 + 60 * u, y: duelMountains.y), zoom: 2.7, blur: t < cue.slam ? 12 : 6)
}

/// The paper left on his head, which rides up out of the Trash with him.
func drawDuelHat(lift: Double, ctx: CGContext) {
    ctx.saveGState()
    ctx.clip(to: CGRect(x: -200, y: -200, width: 1200, height: ground + 200))
    drawSprite("duel-paper", x: duelTrashX + 40, y: ground - (32 + lift) * spritePixel, ctx: ctx)
    ctx.restoreGState()
}

/// 9 to 10 s. He rises out of the Trash, ears flat, with paper on his head. The camera pushes in from the last shot
/// with no cut, and stops while his head is still clear of the caption.
func duelRises(_ t: Double) -> Shot {
    let cue = DuelCue.self
    let lift = ramp(t, cue.rises, 9.5, -13, -7).rounded()
    let eyes: Eyes = t < 9.2 ? .named("closed") : .named("fed-up")
    let push = easeInOut(clamp01((t - cue.rises) / 0.8))
    var shot = DuelSet(
        camera: duelCamera(262, lerp(1.6, 2.25, push), feet: lerp(1350, 1370, push)),
        cats: [DuelCat(coat: .ginger, x: duelTrashX, pose: duelFlatEars(eyes, lift: lift), shade: 0.2, clipped: true)]
    ).shot(t)
    shot.draw(.front) { ctx in
        drawDuelPaper(t, ctx: ctx)
        drawDuelHat(lift: lift, ctx: ctx)
    }
    return duelByMoonlight(
        shot, t: t, mountains: CGPoint(x: 320, y: duelMountains.y), zoom: lerp(2.7, 3.6, push), blur: 6)
}

// MARK: - 10 to 14 s, the charge and the leap

/// 10 to 13 s. He runs left and she runs right, in shots that get shorter and closer.
func duelCharge(_ t: Double) -> Shot {
    let cue = DuelCue.self
    let index = cue.cuts.lastIndex { $0 <= t } ?? 0
    let cut = cue.cuts[index]
    let since = t - cut
    let his = index % 2 == 0
    let runs = his ? -1.0 : 1.0
    let zoom = [1.9, 2.2, 2.5, 2.9, 3.3, 3.7, 4.1][index]
    let x = his ? 196 - 130 * since : 40 + 130 * since
    let step = Int(t / 0.085)
    let pose = Pose(animation: "run", frame: step % 2, flipped: his, lift: step % 2 == 1 ? 1 : 0)
    // Room to run into, ahead of the face.
    var camera = duelCamera(x + 64 + runs * 30 / zoom * 2, zoom, feet: 1350 + 30 * zoom)
    camera.zoom *= duelSnap(t, cut)
    var shot = DuelSet(
        camera: camera, router: false,
        cats: [
            DuelCat(
                coat: his ? .ginger : .calico, x: x, pose: pose, shade: 0.12, warm: 0.35,
                light: CGPoint(x: x + 64 + runs * 90, y: 700))
        ]
    ).shot(t)
    shot.draw(.desktop) { ctx in drawDuelStreaks(t, runs: runs, ctx: ctx) }
    for puff in 0..<Int(since / 0.14 + 1) {
        let at = Double(puff) * 0.14
        let feet = (his ? 196 - 130 * at : 40 + 130 * at) + 64 - runs * 40
        shot.add(Dust(at: CGPoint(x: feet, y: ground), age: since - at, seed: puff * 3 + index))
    }
    shot.shake = 3 + Double(index)
    var look = Look(grade: duelMoonlight, backgroundBlur: 6, bloom: 0.3, backgroundStreak: 60, vignette: 1.3)
    duelBackdrop(&look, shot, t: t, middle: CGPoint(x: 260 + runs * since * 110, y: 225), zoom: zoom * 1.5)
    shot.look = look
    shot.add(HuntBars(size: duelBarSize))
    return shot
}

/// Where each of them is in the leap: her from the left, him from the right, their paws meeting at the clash.
func duelLeap(_ t: Double) -> (calico: Double, ginger: Double, lift: Double) {
    let cue = DuelCue.self
    if t < cue.clash {
        let u = clamp01((t - cue.hush) / (cue.clash - cue.hush))
        return (lerp(10, 92, u), lerp(334, 252, u), lerp(36, 50, sin(.pi / 2 * u)))
    }
    // The shockwave throws them apart, and they are still falling when it cuts.
    let away = easeOut(clamp01((t - cue.shockwave) / 1.75))
    let fall = clamp01((t - cue.thrown) / (cue.reality - cue.thrown))
    return (108 - 84 * away, 236 + 74 * away, 50 + 12 * away - 34 * fall * fall)
}

let duelBigMoon = (middle: CGPoint(x: 236, y: 474), radius: 148.0)

/// 13 to 14 s. The hush: 2 silhouettes drifting together across the moon.
func duelHush(_ t: Double) -> Shot {
    let place = duelLeap(t)
    let cats = [
        DuelCat(coat: .calico, x: place.calico, pose: Pose(animation: "leap", lift: place.lift), shade: 0.94),
        DuelCat(
            coat: .ginger, x: place.ginger, pose: Pose(animation: "leap", flipped: true, lift: place.lift),
            shade: 0.94),
    ]
    var camera = duelCamera(236, ramp(t, DuelCue.hush, DuelCue.clash, 1.2, 1.32, { $0 }))
    camera.middle = 480
    var shot = DuelSet(camera: camera, night: 0.8, moon: duelBigMoon, router: false, cats: cats).shot(t)
    shot.draw(.front) { ctx in drawDuelPetals(13 + (t - 13) * 0.18, ctx: ctx) }
    var look = Look(grade: duelHushed, backgroundBlur: 6, bloom: 0.45, vignette: 1.5)
    duelBackdrop(&look, shot, t: t, middle: CGPoint(x: 300, y: 165), zoom: 2.6)
    shot.look = look
    shot.add(HuntBars(size: duelBarSize))
    return shot
}

/// 14 to 16 s. Their paws meet: one impact frame, black on white, then the shockwave. The camera pulls back as it
/// spreads, and every icon in the Dock jumps.
func duelClash(_ t: Double) -> Shot {
    let cue = DuelCue.self
    let impact = t < cue.impactEnds
    let place = duelLeap(t)
    let centre = CGPoint(x: 236, y: ground - 50 * spritePixel - 54)
    let since = t - cue.shockwave
    let tumbling = t >= cue.thrown
    let pose = { (right: Bool) in
        tumbling
            ? Pose(animation: "fall", frame: Int(t / 0.12) % 2, eyes: .named("hunting"), lift: place.lift)
            : Pose(animation: right ? "swat-right" : "swat-left", frame: 2, lift: place.lift.rounded())
    }
    let spin = 1.9 * easeOut(clamp01((t - cue.thrown) / 2))
    let fade = clamp01(since / 1.2)
    let cats = [
        DuelCat(
            coat: .calico, x: place.calico, pose: pose(true), shade: impact ? 1 : 0.25,
            warm: impact ? 0 : 0.5 - 0.3 * fade, light: centre, spin: -spin),
        DuelCat(
            coat: .ginger, x: place.ginger, pose: pose(false), shade: impact ? 1 : 0.25,
            warm: impact ? 0 : 0.5 - 0.3 * fade, light: centre, spin: spin),
    ]
    let back = easeOut(clamp01((t - cue.shockwave) / 0.9))
    var camera = duelCamera(236, lerp(2.1, 1, back) * (1 + punch(t, cue.clash, 0.2)))
    camera.middle = lerp(510, 584, back)

    // The wave reaches each icon in turn.
    let icons = duelIcons.indices.map { i in
        let start = cue.icons + abs(duelIcons[i].midX - 236) / 1100
        return (
            i, bounce(t - start, size: 64, decay: 2.2, speed: 7),
            wobble(t - start, size: 0.32 * (i % 2 == 0 ? 1 : -1), decay: 3, speed: 13)
        )
    }
    var shot = DuelSet(
        camera: camera, night: 0.7, moon: duelBigMoon, glow: 0.5,
        routerLift: bounce(t - cue.icons - 0.05, size: 44, decay: 2.4, speed: 7.5),
        icons: impact ? [] : icons, cats: cats
    ).shot(t)
    if impact {
        shot.draw(.desktop) { ctx in
            ctx.setFillColor(CGColor(gray: 1, alpha: 1))
            ctx.fill(CGRect(x: -600, y: -600, width: 2200, height: 2200))
        }
    } else {
        shot.draw(.desktop) { ctx in
            drawDuelLight(at: centre, radius: 330, strength: 0.75 * exp(-max(0, since) * 1.6), ctx: ctx)
            for ring in 0..<3 {
                let age = since - Double(ring) * 0.13
                guard age > 0 && age < 1.5 else { continue }
                let r = 30 + 430 * easeOut(age / 1.5)
                ctx.setFillColor(CGColor(srgbRed: 1, green: 0.93, blue: 0.74, alpha: 0.9 * (1 - age / 1.5)))
                let dots = 120
                for dot in 0..<dots {
                    let angle = Double(dot) / Double(dots) * 2 * .pi
                    fillDuelPixel(
                        centre.x + cos(angle) * r, centre.y + sin(angle) * r * 0.8, size: ring == 0 ? 8 : 4, ctx: ctx)
                }
            }
        }
    }
    shot.draw(.front) { ctx in
        if !impact { drawDuelPetals(13.18 + (t - 14) * 0.4, blast: easeOut(clamp01(since / 1.4)), ctx: ctx) }
        drawDuelSpark(at: centre, age: (t - cue.clash) * 0.5, size: 110, ctx: ctx)
    }
    if !impact { shot.flash = flash(t, cue.impactEnds, 0.85, decay: 9) }
    shot.shake = shake(t, cue.clash, 30) + shake(t, cue.shockwave, 34)
    var look = Look(
        grade: impact ? Grade(saturation: 0, contrast: 1.4) : Grade.mix(duelBlast, duelMoonlight, 0.6 * fade),
        backgroundBlur: 4, bloom: impact ? 0 : 0.5)
    duelBackdrop(&look, shot, t: t, middle: CGPoint(x: 300, y: 211), zoom: lerp(2.6, 2, back))
    shot.look = look
    shot.add(HuntBars(size: duelBarSize))
    return shot
}

// MARK: - 16 to 20 s, the truth

/// The plain desktop, with a work window and 2 tiny cats. Her blow was one soft pat. He gets on the router and she
/// shuffles off, the camera pushes in, and the film look comes back as her paw goes up for frame 0.
func duelReality(_ t: Double) -> Shot {
    let cue = DuelCue.self
    let on = easeInOut(clamp01((t - cue.sits) / (cue.sat - cue.sits)))
    var calico: Pose
    if let swat = duelSwat(t, [duration], right: false) {
        calico = swat
    } else if t < 16.45 {
        // The strike held, then the paw going down, in no hurry.
        calico = Pose(animation: "swat-left", frame: t < 16.25 ? 2 : 3)
    } else if t < cue.sits {
        calico = Pose(eyes: t < cue.glance ? .gaze(-1, 0) : .gaze(-1, 1))
    } else if t < cue.sat {
        calico = Pose(animation: "walk", frame: Int((t - cue.sits) / 0.1) % 4)
    } else {
        calico = Pose(eyes: .named("fed-up"))
    }
    var ginger = Pose(eyes: .named(t < 16.4 ? "closed" : "happy"))
    if t >= 16.7 { ginger.eyes = t < cue.glance ? .gaze(1, 0) : .gaze(1, 1) }
    if t >= cue.sits { ginger.eyes = on < 1 ? .gaze(0, 0) : .named("happy") }
    ginger.lift = duelRouterTop * on + (8 * sin(.pi * on)).rounded()

    let film = easeInOut(clamp01((t - cue.filmBack) / (duration - cue.filmBack)))
    let push = easeInOut(clamp01((t - cue.sits) / (19.6 - cue.sits)))
    let camera = duelCamera(
        lerp(duelWide.x, duelFrame0.x, push), lerp(duelWide.zoom, duelFrame0.zoom, push),
        feet: lerp(duelWide.feet, duelFrame0.feet, push))
    var shot = DuelSet(
        camera: camera, night: 0, glow: lerp(0.3, 0.6, film), satOn: on >= 1,
        cats: [
            DuelCat(
                coat: .ginger, x: lerp(duelGingerSpot, duelGingerOnRouter, on), pose: ginger, warm: 0.3 * film),
            DuelCat(
                coat: .calico, x: lerp(duelCalicoSpot, duelCalicoAside, on), pose: calico, warm: 0.3 * film),
        ]
    ).shot(t)
    // The work, which goes away down into the Dock as he sits.
    let away = easeIn(clamp01((t - cue.sits) / 0.35))
    if away < 1 {
        var layers = shot.layers
        let work = Drawing(depth: .desktop) { ctx in
            ctx.saveGState()
            // It sits behind the Dock, clear of the caption.
            ctx.clip(to: CGRect(x: -600, y: -600, width: 2200, height: ground + 600))
            let target = CGPoint(x: 169, y: 795)
            ctx.translateBy(x: target.x, y: target.y)
            ctx.scaleBy(x: 1 - away, y: 1 - away)
            ctx.translateBy(x: -target.x, y: -target.y + 376)
            PlayfightWork.draw(t - cue.reality + PlayfightCue.cut + 3, ctx: ctx)
            ctx.restoreGState()
        }
        layers.insert(work, at: 0)
        shot.layers = layers
    }
    if t >= cue.sits {
        shot.look = Look(
            grade: Grade.mix(Grade(), duelGold, film), backgroundBlur: 6 * film, bloom: 0.3 * film,
            grain: 0.07 * film)
        shot.add(HuntBars(size: duelBarSize * film))
    }
    return shot
}

// MARK: - The edit

func duelScene(_ t: Double) -> Shot {
    let cue = DuelCue.self
    switch t {
    case ..<cue.wide: return duelColdOpen(t)
    case ..<cue.exchange: return duelWideShot(t)
    case ..<cue.over: return duelExchange(t)
    case ..<cue.landing: return duelOver(t)
    case ..<cue.blow: return duelBehindYou(t)
    case ..<cue.rises: return duelIntoTrash(t)
    case ..<cue.charge: return duelRises(t)
    case ..<cue.hush: return duelCharge(t)
    case ..<cue.clash: return duelHush(t)
    case ..<cue.reality: return duelClash(t)
    default: return duelReality(t)
    }
}

/// The captions, each up until the next. An empty one clears the screen.
let duelCaptions: [(Double, String)] = [
    (0, "there's *one* warm spot"),
    (DuelCue.exchange, ""),
    // Long, so it stays up while he bolts back to the router.
    (DuelCue.slam, "I'm gonna have\nto buy a *second* WiFi router"),
    (DuelCue.cuts[1], ""),
    (DuelCue.reality, "what I *actually* see"),
    (18.5, ""),
]

#endif

// MARK: - Sound

#if SOUND

/// The theme, down to its bass and chords for the moon, and to quiet chords alone when it cuts to the real desktop. All
/// of it comes back as ginger sits.
func duelMusic(_ parts: Set<Part>) -> Track {
    let cue = DuelCue.self
    let out = Track(seconds: duration)
    for part in parts {
        let theme = music([part])
        for i in 0..<min(out.samples.count, theme.samples.count) {
            let t = Double(i) / sampleRate
            var level = 1.0
            switch t {
            case cue.dark..<cue.exchange: level = part == .drums || part == .melody ? 0 : 0.8
            case cue.hush..<cue.clash: level = part == .chords ? 0.5 : 1
            case cue.reality..<cue.sits: level = part == .chords ? 0.45 : 0
            default: break
            }
            // A few milliseconds' fade either side of each change, so the jumps do not click.
            let edges = [cue.dark, cue.exchange, cue.hush, cue.clash, cue.reality, cue.sits]
            let edge = edges.map { clamp01(abs(t - $0) / 0.004) }.min() ?? 1
            out.samples[i] += theme.samples[i] * Float(level * edge)
        }
    }
    return out
}

extension Effects {
    /// A film punch: a crack of noise over a short low knock.
    func duelPunch(_ at: Double, gain: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: 0.12, gain: 0.8 * gain) { u in
            filter(noise.next(), cutoff: 700 + 3800 * exp(-u * 60)) * min(1, u * 900) * exp(-u * 34)
        }
        track.add(
            at: at, length: 0.2, gain: 0.7 * gain,
            glide(from: 240, to: 70, over: 0.12) >>> { $0 * min(1, $1 * 400) * exp(-$1 * 18) })
    }

    /// A gong: a cluster of tones that do not line up, blooming then dying away.
    func duelGong(_ at: Double, gain: Double, length: Double) {
        let tones = [(116.0, 1.0), (173.0, 0.7), (231.0, 0.6), (307.0, 0.45), (421.0, 0.3), (566.0, 0.2)]
        track.add(at: at, length: length, gain: gain) { u in
            var sum = 0.0
            for (i, tone) in tones.enumerated() {
                let swell = min(1, u * (60 - Double(i) * 8))
                sum += tone.1 * swell * exp(-u * (1 + 0.45 * Double(i))) * sin(2 * .pi * tone.0 * u)
            }
            return sum * 0.4
        }
    }

    /// A drum with a skin, for the charge.
    func duelDrum(_ at: Double, gain: Double) {
        track.add(
            at: at, length: 0.28, gain: gain,
            glide(from: 210, to: 105, over: 0.1) >>> { $0 * min(1, $1 * 400) * exp(-$1 * 13) })
        tick(at, gain: 0.25 * gain)
    }

    /// Tin: the Trash being hit.
    func duelTin(_ at: Double, gain: Double) {
        track.add(at: at, length: 0.35, gain: gain) { u in
            let ring = sin(2 * .pi * 523 * u) + 0.7 * sin(2 * .pi * 811 * u) + 0.5 * sin(2 * .pi * 1277 * u)
            return ring * 0.4 * min(1, u * 500) * exp(-u * 14)
        }
    }

    /// The duel video's sound effects.
    func duel() {
        let cue = DuelCue.self
        // The cold open, and the wind-up at the end that swings into it.
        for (i, hit) in cue.slaps.enumerated() {
            swipe(hit, gain: 0.7)
            duelPunch(hit, gain: i == 0 ? 0.9 : 0.7)
        }
        swipe(duration, gain: 0.7)
        // The light going, a gong, and wind.
        whoosh(cue.wide, length: 0.25, gain: 0.25)
        huntThump(cue.dark, gain: 0.6)
        duelGong(cue.dark, gain: 0.4, length: 2.4)
        whoosh(2.5, length: 1.5, gain: 0.12)
        for i in 0..<6 { tick(cue.crouch + Double(i) * 0.125, gain: 0.08) }
        // The exchange.
        for (i, hit) in cue.blows.enumerated() {
            swipe(hit, gain: 0.7)
            duelPunch(hit, gain: i == 2 ? 1 : 0.75)
        }
        // Over his head.
        whoosh(cue.takeOff, length: 0.85, gain: 0.35)
        swipe(cue.miss, gain: 0.5)
        huntThump(cue.landing, gain: 0.25)
        blip(cue.raise, 84, gain: 0.06)
        blip(cue.turns, 91, gain: 0.08)
        // The blow, the flight and the Trash.
        swipe(cue.blow, gain: 0.7)
        duelPunch(cue.blow, gain: 1.1)
        huntSlide(cue.flight, from: 1100, to: 320, length: 0.38, gain: 0.14)
        huntThump(cue.slam, gain: 0.9)
        for (delay, gain) in [(0.0, 0.3), (0.16, 0.16), (0.31, 0.1), (0.42, 0.06)] {
            duelTin(cue.slam + delay, gain: gain)
        }
        pop(cue.peek, 0.8)
        tick(9.2, gain: 0.15)
        // The charge: drums on every beat, then every half, then every quarter, and feet.
        let beats = [10, 10.5, 11, 11.25, 11.5, 11.75] + (0..<8).map { 12 + Double($0) * 0.125 }
        for (i, at) in beats.enumerated() { duelDrum(at, gain: 0.45 + 0.03 * Double(i)) }
        for cut in cue.cuts { whoosh(cut - 0.04, length: 0.2, gain: 0.22) }
        for i in 0..<34 { tick(cue.charge + Double(i) * 0.085, gain: 0.07) }
        // The hush: wind, and one small sound.
        whoosh(cue.hush, length: 1, gain: 0.14)
        blip(13.5, 96, gain: 0.03)
        // The clash.
        duelPunch(cue.clash, gain: 1.3)
        huntThump(cue.clash, gain: 1)
        duelGong(cue.clash, gain: 0.6, length: 1.98)
        whoosh(cue.shockwave, length: 1.1, gain: 0.45)
        for i in 0..<4 { pop(cue.icons + 0.46 + Double(i) * 0.06, 0.6 + 0.1 * Double(i)) }
        // The truth: one soft pat, and typing that does not keep time.
        tick(cue.reality, gain: 0.3)
        var at = cue.reality + 0.35
        for i in 0..<16 where at < cue.sits - 0.1 {
            tick(at, gain: 0.08 + 0.04 * Double(i % 3))
            at += [0.09, 0.12, 0.08, 0.21, 0.1][i % 5]
        }
        // He sits on the router. She sighs.
        whoosh(cue.sits, length: 0.3, gain: 0.15)
        pop(cue.sat, 0.9)
        purr(cue.sat + 0.1)
        sigh(18.9)
    }
}

#endif
