// The catman video, made 2026-12-10. A short film, 70 seconds long. Ginger stalks the calico while she sleeps in
// the only warm light on a dark, rainy Dock. Just as his paw comes down, Catman, the black cat in a slate blue mask
// and cape, tackles him. They fight behind her, ginger runs, and Catman stands guard. She sleeps through all of it.
//
// The film is drawn by its own renderer, not film.swift's: the night needs a Dock longer than the screenshot's, a
// light that falls off round the calico, lightning that turns the cats to silhouettes, and shots with a near and a
// far plane. It still uses film.swift's layers, grade and grain.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
#endif

/// Ginger stalks the calico. Catman stops him.
struct CatmanVideo: Video {
    let name = "catman"
    var length: Double { CatmanCue.end }
    #if PICTURE
    func scene(_ t: Double) -> Shot { catmanScene(t) }
    var captions: [(Double, String)] { [] }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.catman() }
    func musicParts(_ parts: Set<Part>) -> Track { catmanScore(parts) }
    var barLines: [Double] {
        [
            0, CatmanCue.wide, CatmanCue.lightning, CatmanCue.stir, CatmanCue.gone, CatmanCue.behind, CatmanCue.cuts,
            CatmanCue.pawUp, CatmanCue.tackle, CatmanCue.fight, CatmanCue.reveal, CatmanCue.stirAgain, CatmanCue.signal,
            CatmanCue.title,
        ]
    }
    #endif
}

/// Every moment the picture and the sound share, in seconds.
enum CatmanCue {
    // The stalk.
    static let blink = 1.2
    static let narrow = 2.2
    static let wide = 3.0
    static let calicoEye = 6.0
    static let snore = 6.6
    static let pov = 8.0
    static let lightning = 12.0
    static let stir = 14.0
    static let twitch = 14.3
    static let sigh = 16.0
    static let close = 16.5
    static let slideBack = 17.3
    static let grin = 18.0
    static let gone = 20.0
    static let lightningAgain = 21.3
    static let behind = 23.0
    static let cuts = 26.0
    /// When each fast cut starts, on a heartbeat. The last ends at `pawUp`.
    static let cutTimes = [26.0, 26.8, 27.4, 28.0, 28.5, 28.9, 29.2, 29.5, 29.7]
    static let pawUp = 30.0
    /// The tilt stops dead on the claws, with the red flash.
    static let red = 31.0
    static let breath = 32.6
    // The twist.
    static let pawDown = 34.0
    static let tackle = 35.2
    static let freeze = 35.35
    static let plotTwist = 36.0
    // The fight.
    static let fight = 38.0
    static let tuft = 42.4
    static let legsIt = 45.0
    /// Ginger turns and his legs spin on the spot, then he bolts off to the left.
    static let scrabble = 45.35
    static let bolt = 45.85
    static let crash = 46.6
    // The protector.
    static let reveal = 48.0
    static let thunder = 49.0
    static let leaving = 51.4
    static let stirAgain = 52.0
    static let twitchAgain = 52.3
    static let rollOver = 54.0
    static let lookUp = 55.4
    // The cat signal.
    static let signal = 57.0
    static let yawn = 61.4
    static let title = 64.0
    static let nap = 66.0
    static let end = 70.0
    /// Lightning strikes: when, and how bright. Each flickers twice, then fades.
    static let strikes: [(at: Double, strength: Double)] = [
        (lightning, 1), (lightningAgain, 0.9), (tackle, 0.9), (38.3, 0.7), (39.5, 0.9), (40.3, 0.6), (41.4, 0.9),
        (42.9, 0.7), (43.7, 1), (44.5, 0.6), (reveal, 1), (50.6, 0.35), (59.5, 0.3), (66.8, 0.25),
    ]
}

/// The view along the Dock through ginger's eyes, and the apps' running dots going out as it passes them.
enum CatmanPOV {
    static let from = -330.0
    static let to = 30.0
    /// The middles of the apps on the Dock, in points: Critters, then the others over and over off to the left.
    static let apps = Array(stride(from: 346.0, to: -690, by: -66))

    /// When the running dot under an app goes out: as ginger's view passes it. Nil keeps it lit.
    static func dotOut(_ x: Double) -> Double? {
        guard x < 60 else { return nil }
        let u = (x - from) / (to - from)
        guard u > 0 else { return CatmanCue.pov }
        return CatmanCue.pov + (CatmanCue.lightning - CatmanCue.pov) * u
    }
}

#if PICTURE

// MARK: - The world

/// Places on the Dock, in screen points: the left edge of each cat's window.
enum CatmanPlace {
    static let calico = 230.0
    /// Catman's perch, over the Trash.
    static let perch = 366.0
    static let gingerStart = -260.0
    /// Where ginger sits to strike, behind her.
    static let strike = 112.0
    /// Where Catman stands guard over her.
    static let watch = 140.0
    /// The middle of her face, asleep facing right.
    static let calicoFace = CGPoint(x: calico + 86, y: ground - 34)
    static let pool = CGPoint(x: calico + 64, y: ground - 24)
}

/// Ginger's window along the Dock as he stalks her.
func catmanGingerX(_ t: Double) -> Double {
    if t < CatmanCue.lightning {
        return lerp(CatmanPlace.gingerStart, -60, t / CatmanCue.lightning)
    }
    return lerp(-60, -40, easeOut(clamp01((t - CatmanCue.lightning) / 2)))
}

/// The Dock for the film: longer than the screenshot's, running off into the dark on the left.
enum CatmanDock {
    static let left = -720.0
    static let right = 470.0
    static let bottom = 836.5
    static let iconTop = 766.0
    static let dotY = 831.0
    static let pitch = 66.0
    static let trash = 430.0
    static let divider = 388.0
    static let critters = 346.0

    /// An icon from desktop.webp by its centre on the real Dock, without the running dot under it.
    static func crop(_ centre: Double, width: Double = 56) -> CGImage? {
        desktop.cropping(
            to: CGRect(
                x: (centre - width / 2) * pixelsPerPoint, y: iconTop * pixelsPerPoint, width: width * pixelsPerPoint,
                height: (828 - iconTop) * pixelsPerPoint))
    }
    static let xcode = crop(37)
    static let music = crop(103)
    static let messages = crop(169)
    static let divide = crop(217.5, width: 8)
    static let bin = crop(264.75)

    /// The apps, by their centres: Xcode, Music and Messages over and over off to the left, then Critters.
    static let apps: [(x: Double, image: CGImage?)] = {
        let cycle = [messages, music, xcode]
        return CatmanPOV.apps.enumerated().map { i, x in (x, i == 0 ? nil : cycle[(i - 1) % 3]) }
    }()

    static func draw(_ t: Double, ctx: CGContext) {
        guard let cap = GroundedDock.cap, let strip = GroundedDock.strip else { return }
        let y = ground - 1
        let h = bottom - ground + 2
        let capWidth = GroundedDock.capWidth
        ctx.saveGState()
        ctx.interpolationQuality = .high
        drawImage(strip, in: CGRect(x: left + capWidth, y: y, width: right - left - 2 * capWidth, height: h), ctx: ctx)
        drawImage(cap, in: CGRect(x: right - capWidth, y: y, width: capWidth + 1, height: h), ctx: ctx)
        func place(_ image: CGImage?, _ centre: Double, width: Double = 56) {
            guard let image else { return }
            drawImage(
                image, in: CGRect(x: centre - width / 2, y: iconTop, width: width, height: 828 - iconTop), ctx: ctx)
        }
        for app in apps {
            if let image = app.image {
                place(image, app.x)
            } else {
                drawImage(
                    sprite("critters-icon"), in: CGRect(x: app.x - 25, y: 771, width: 50, height: 50), ctx: ctx)
            }
        }
        place(divide, divider, width: 8)
        place(bin, trash)
        ctx.restoreGState()
    }

    /// The running dots, glowing faintly, each going out with a flicker.
    static func drawDots(_ t: Double, ctx: CGContext) {
        for app in apps {
            var on = 1.0
            if let out = CatmanPOV.dotOut(app.x), t >= out {
                let since = t - out
                on = since < 0.12 ? (Int(since * 60) % 2 == 0 ? 0.4 : 0.9) : 0
            }
            guard on > 0 else { continue }
            ctx.setFillColor(CGColor(srgbRed: 0.75, green: 0.86, blue: 1, alpha: 0.9 * on))
            ctx.fillEllipse(in: CGRect(x: app.x - 1.8, y: dotY - 1.8, width: 3.6, height: 3.6))
            ctx.setFillColor(CGColor(srgbRed: 0.5, green: 0.7, blue: 1, alpha: 0.25 * on))
            ctx.fillEllipse(in: CGRect(x: app.x - 5, y: dotY - 5, width: 10, height: 10))
        }
    }
}

// MARK: - Cameras and figures

/// A camera on the night world: the screen point in the middle of the picture, and video pixels per point.
struct NightCam {
    var x: Double
    var y: Double
    var scale: Double

    func apply(_ ctx: CGContext) {
        ctx.translateBy(x: width / 2, y: height / 2)
        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: -x, y: -y)
    }

    func onScreen(_ p: CGPoint) -> CGPoint {
        CGPoint(x: width / 2 + (p.x - x) * scale, y: height / 2 + (p.y - y) * scale)
    }

    static func mix(_ a: NightCam, _ b: NightCam, _ u: Double) -> NightCam {
        NightCam(x: lerp(a.x, b.x, u), y: lerp(a.y, b.y, u), scale: exp(lerp(log(a.scale), log(b.scale), u)))
    }

    /// The camera a layer `depth` times as far away sees: it moves and zooms less, about `anchor`.
    func parallax(_ depth: Double, anchor: CGPoint) -> NightCam {
        NightCam(
            x: anchor.x + (x - anchor.x) / depth, y: anchor.y + (y - anchor.y) / depth,
            scale: scale * (1 + (1 / depth - 1) * 0.4))
    }
}

/// A sprite placed on the Dock.
struct Figure {
    var name: String
    /// The left edge of its 32-pixel cat frame, in points.
    var x: Double
    /// Points above the Dock.
    var lift = 0.0
    var flipped = false
    /// A Catman sprite: 64 by 48, with the cat frame at (16, 12).
    var padded = false
    /// The sprite of its eyes alone, drawn over the dark so they shine.
    var glow: String? = nil
    var squash = (x: 1.0, y: 1.0)
    /// How much bigger than the usual pixel size it is drawn.
    var size = 1.0
    var alpha = 1.0

    func draw(_ name: String? = nil, ctx: CGContext) {
        let p = spritePixel * size
        let image = sprite(name ?? self.name)
        let w = Double(image.width) * p
        let h = Double(image.height) * p
        let left = x - (padded ? 16 * p : 0)
        let feet = ground - lift
        let top = feet - (padded ? 44 : 32) * p
        ctx.saveGState()
        ctx.setAlpha(alpha)
        ctx.translateBy(x: left + w / 2, y: feet)
        ctx.scaleBy(x: squash.x, y: squash.y)
        ctx.translateBy(x: -(left + w / 2), y: -feet)
        ctx.interpolationQuality = .none
        drawImage(image, in: CGRect(x: left, y: top, width: w, height: h), flipped: flipped, ctx: ctx)
        ctx.restoreGState()
    }
}

/// A large sprite in screen space, such as a close-up: `px` video pixels to a sprite pixel, its middle at `centre`.
struct Art {
    var name: String
    var centre: CGPoint
    var px: Double
    var flipped = false
    var alpha = 1.0

    func rect(_ image: CGImage) -> CGRect {
        let w = Double(image.width) * px
        let h = Double(image.height) * px
        return CGRect(x: centre.x - w / 2, y: centre.y - h / 2, width: w, height: h)
    }

    func draw(_ name: String? = nil, ctx: CGContext) {
        let image = sprite(name ?? self.name)
        ctx.saveGState()
        ctx.setAlpha(alpha)
        ctx.interpolationQuality = .none
        drawImage(image, in: rect(image), flipped: flipped, ctx: ctx)
        ctx.restoreGState()
    }

    /// Where a sprite pixel lands on screen.
    func point(_ x: Double, _ y: Double) -> CGPoint {
        let image = sprite(name)
        let r = rect(image)
        let sx = flipped ? Double(image.width) - x : x
        return CGPoint(x: r.minX + sx * px, y: r.minY + y * px)
    }
}

// MARK: - A shot

/// Everything in one frame of the film.
struct NightShot {
    var cam = NightCam(x: 200, y: ground - 60, scale: 2)
    var sky = true
    var dock = true
    /// Cats and props on the Dock, drawn sharp.
    var near: [Figure] = []
    /// Extra drawing with the near cats, in points: dust, a tuft of fur, rain off a cape.
    var nearExtras: [(CGContext) -> Void] = []
    /// Cats on a plane behind, through their own camera, out of focus.
    var far: [Figure] = []
    var farCam: NightCam? = nil
    var farExtras: [(CGContext) -> Void] = []
    var farBlur = 0.0
    /// Large art in screen space, lit like the cats: the close-ups.
    var art: [Art] = []
    /// Screen-space drawing that shines in the dark, over everything lit: reflections, the cat signal.
    var shine: [(CGContext) -> Void] = []
    /// Drawing in the sky, in screen space, behind the Dock: the title, the clouds' signal.
    var skyArt: [(CGContext) -> Void] = []
    var clouds = 0.0
    var bolt: Double? = nil

    /// The dark: the colour everything is lit by away from the calico's light.
    var ambient = (0.09, 0.11, 0.2)
    /// The calico's warm light: its radius in points, and how strong.
    var pool = 150.0
    var poolStrength = 1.0
    /// Lightning: how bright the sky flashes, and how much of it lights the cats from the front.
    var skyFlash = 0.0
    var frontFlash = 0.0
    /// A bright edge along the tops of the cats, lit from behind.
    var rim = 0.0

    var rain = 1.0
    var nearBlur = 0.0
    var dockBlur = 0.0
    var whip = 0.0
    var shake = 0.0
    /// Extra light on the far plane alone, so a background action reads without lighting the rest.
    var farFlash = 0.0
    var white = 0.0
    var red = 0.0
    var grade = Grade(
        gain: (0.92, 0.98, 1.1), lift: (0.0, 0.004, 0.016), saturation: 0.9, contrast: 1.12, exposure: 0)
    /// Close to the lens and far out of focus: ginger's whiskers, when we see through his eyes.
    var lens: [(CGContext) -> Void] = []
    /// Over the bars, after the grade: the plot twist label and the title.
    var overlays: [(CGContext) -> Void] = []
}

/// The film's look: black bars, top and bottom, over the areas TikTok covers anyway.
let catmanBars = 300.0

func catmanScene(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catHidden = true
    let night = catmanShot(t)
    shot.add(Drawing(depth: .screen) { ctx in catmanFilm(night, t: t, ctx: ctx) })
    return shot
}

// MARK: - Light

let warmLight = CGGradient(
    colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
    colors: [
        CGColor(srgbRed: 1, green: 0.74, blue: 0.46, alpha: 1),
        CGColor(srgbRed: 1, green: 0.6, blue: 0.32, alpha: 0.45),
        CGColor(srgbRed: 1, green: 0.5, blue: 0.25, alpha: 0),
    ] as CFArray, locations: [0, 0.45, 1])!

/// What everything on the Dock is lit by: the dark, the warm pool round the calico, and any lightning in front.
func lightMap(_ s: NightShot, cam: NightCam, flash: Double) -> CIImage {
    filmLayer { c in
        let (r, g, b) = s.ambient
        c.setFillColor(
            CGColor(
                srgbRed: min(1, r + 0.85 * flash), green: min(1, g + 0.9 * flash), blue: min(1, b + flash), alpha: 1))
        c.fill(CGRect(x: 0, y: 0, width: width, height: height))
        guard s.pool > 0, s.poolStrength > 0 else { return }
        let centre = cam.onScreen(CatmanPlace.pool)
        c.setBlendMode(.plusLighter)
        c.setAlpha(s.poolStrength)
        c.drawRadialGradient(
            warmLight, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: s.pool * cam.scale * 1.6,
            options: [])
    }
}

extension CIImage {
    /// Multiplied by a light map, keeping its own transparency.
    func lit(by light: CIImage) -> CIImage {
        light.applyingFilter("CIMultiplyCompositing", parameters: [kCIInputBackgroundImageKey: self])
            .applyingFilter("CISourceInCompositing", parameters: [kCIInputBackgroundImageKey: self])
    }

    /// A bright edge along the tops of whatever is drawn, as light from behind catches it.
    func rimmed(_ amount: Double) -> CIImage {
        guard amount > 0 else { return self }
        let colour = CIImage(color: CIColor(red: 0.8 * amount, green: 0.88 * amount, blue: amount, alpha: amount))
            .cropped(to: extent)
        // Moved down 3 pixels: in Core Image's coordinates, y goes up.
        let below = transformed(by: CGAffineTransform(translationX: 0, y: -3))
        let edge = colour.applyingFilter("CISourceInCompositing", parameters: [kCIInputBackgroundImageKey: self])
            .applyingFilter("CISourceOutCompositing", parameters: [kCIInputBackgroundImageKey: below])
        return edge.composited(over: self)
    }
}

// MARK: - Drawing a shot

/// The sky: deep blue fading to black at the top, with the wallpaper's water just showing, and clouds.
func drawSky(_ s: NightShot, cam: NightCam, t: Double, ctx: CGContext) {
    let top = CGColor(srgbRed: 0.01, green: 0.015, blue: 0.04, alpha: 1)
    let low = CGColor(srgbRed: 0.06, green: 0.08, blue: 0.16, alpha: 1)
    let gradient = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [top, low] as CFArray, locations: [0, 1])!
    let skyCam = cam.parallax(3, anchor: CatmanPlace.pool)
    let horizon = skyCam.onScreen(CGPoint(x: 0, y: ground)).y
    ctx.drawLinearGradient(
        gradient, start: CGPoint(x: 0, y: horizon - 1600 * skyCam.scale / 2), end: CGPoint(x: 0, y: horizon),
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    ctx.saveGState()
    skyCam.apply(ctx)
    ctx.setAlpha(0.35)
    ctx.interpolationQuality = .high
    let size = CGSize(width: Double(desktop.width) / pixelsPerPoint, height: Double(desktop.height) / pixelsPerPoint)
    // The lake once across, mirrored out to the sides, under the dark sky. The screenshot's own Dock is cut off.
    ctx.clip(to: CGRect(x: -10_000, y: -10_000, width: 20_000, height: 10_000 + ground - 12))
    for column in -2...1 {
        drawImage(
            desktop, in: CGRect(x: Double(column) * size.width, y: 0, width: size.width, height: size.height),
            flipped: column % 2 != 0, ctx: ctx)
    }
    ctx.restoreGState()
    if s.clouds > 0 { drawClouds(s.clouds, cam: skyCam, t: t, ctx: ctx) }
    if let bolt = s.bolt { drawBolt(bolt, cam: skyCam, ctx: ctx) }
}

/// Storm clouds: heaps of soft dark blobs, drifting.
func drawClouds(_ amount: Double, cam: NightCam, t: Double, ctx: CGContext) {
    ctx.saveGState()
    cam.apply(ctx)
    for i in 0..<70 {
        let x = -900 + 1800 * hash(i * 5 + 1) + t * (4 + 6 * hash(i * 5 + 4))
        let y = -700 + 1100 * hash(i * 5 + 2)
        let r = 60 + 140 * hash(i * 5 + 3)
        let shade = 0.1 + 0.12 * hash(i * 7)
        ctx.setFillColor(CGColor(srgbRed: shade, green: shade * 1.1, blue: shade * 1.5, alpha: 0.5 * amount))
        ctx.fillEllipse(in: CGRect(x: x - r, y: y - r * 0.55, width: r * 2, height: r * 1.1))
    }
    ctx.restoreGState()
}

/// A forked bolt of lightning far off in the sky.
func drawBolt(_ seed: Double, cam: NightCam, ctx: CGContext) {
    ctx.saveGState()
    cam.apply(ctx)
    var p = CGPoint(x: -150 + 500 * hash(Int(seed * 10)), y: 180)
    let path = CGMutablePath()
    path.move(to: p)
    for i in 0..<14 {
        p.x += -18 + 36 * hash(Int(seed * 100) + i)
        p.y += 30
        path.addLine(to: p)
    }
    ctx.setLineJoin(.miter)
    ctx.setStrokeColor(CGColor(srgbRed: 0.7, green: 0.8, blue: 1, alpha: 0.5))
    ctx.setLineWidth(6)
    ctx.addPath(path)
    ctx.strokePath()
    ctx.setStrokeColor(CGColor(gray: 1, alpha: 1))
    ctx.setLineWidth(2)
    ctx.addPath(path)
    ctx.strokePath()
    ctx.restoreGState()
}

/// Rain falling past the lens, faster and bigger than the rain behind.
func drawCatmanRain(_ amount: Double, t: Double, ctx: CGContext) {
    guard amount > 0 else { return }
    ctx.saveGState()
    ctx.setLineCap(.round)
    let span = 2200.0
    for i in 0..<160 {
        let near = hash(i * 3 + 9)
        let length = 40 + 120 * near
        let speed = 1500 + 1700 * near
        let y = (hash(i * 3 + 2) * span + t * speed).truncatingRemainder(dividingBy: span) - 140
        let x = hash(i * 3) * 1240 - 80 + 0.12 * y
        ctx.setStrokeColor(CGColor(srgbRed: 0.72, green: 0.8, blue: 1, alpha: (0.06 + 0.16 * near) * amount))
        ctx.setLineWidth(1 + 2.5 * near)
        ctx.move(to: CGPoint(x: x, y: y))
        ctx.addLine(to: CGPoint(x: x + 0.12 * length, y: y + length))
        ctx.strokePath()
    }
    ctx.restoreGState()
}

/// Draws a shot over the whole frame. The world is built in layers and graded through Core Image, straight into
/// the frame's pixels, then the bars and labels go on top.
func catmanFilm(_ s: NightShot, t: Double, ctx: CGContext) {
    var cam = s.cam
    if s.shake > 0 {
        cam.x += s.shake / cam.scale * sin(t * 83)
        cam.y += s.shake / cam.scale * cos(t * 71)
    }
    let skyLight = filmLayer { c in
        let (r, g, b) = s.ambient
        let f = s.skyFlash
        c.setFillColor(
            CGColor(
                srgbRed: min(1, r * 3 + 1.4 * f), green: min(1, g * 3 + 1.5 * f), blue: min(1, b * 3 + 1.7 * f),
                alpha: 1))
        c.fill(CGRect(x: 0, y: 0, width: width, height: height))
    }
    var frame = filmLayer { c in
        c.setFillColor(CGColor(gray: 0, alpha: 1))
        c.fill(CGRect(x: 0, y: 0, width: width, height: height))
        if s.sky { drawSky(s, cam: cam, t: t, ctx: c) }
    }.lit(by: skyLight).blurred(3 + s.farBlur * 0.5).streaked(s.whip)
    let skyArt = filmLayer { c in
        for draw in s.skyArt { draw(c) }
    }
    frame = skyArt.composited(over: frame)

    let catLight = lightMap(s, cam: cam, flash: s.frontFlash)
    if let farCam = s.farCam, !s.far.isEmpty || !s.farExtras.isEmpty {
        let farLight = lightMap(s, cam: farCam, flash: s.frontFlash + s.farFlash)
        let far = filmLayer { c in
            farCam.apply(c)
            for figure in s.far { figure.draw(ctx: c) }
            for draw in s.farExtras { draw(c) }
        }.lit(by: farLight).rimmed(s.rim).blurred(s.farBlur)
        frame = far.composited(over: frame)
    }
    if s.dock {
        let dock = filmLayer { c in
            cam.apply(c)
            CatmanDock.draw(t, ctx: c)
        }.lit(by: lightMap(s, cam: cam, flash: s.frontFlash * 0.8 + s.skyFlash * 0.25)).blurred(s.dockBlur)
            .streaked(s.whip)
        frame = dock.composited(over: frame)
    }
    let near = filmLayer { c in
        c.saveGState()
        cam.apply(c)
        for figure in s.near { figure.draw(ctx: c) }
        for draw in s.nearExtras { draw(c) }
        c.restoreGState()
        for art in s.art { art.draw(ctx: c) }
    }.lit(by: catLight).rimmed(s.rim).blurred(s.nearBlur).streaked(s.whip)
    frame = near.composited(over: frame)

    let shine = filmLayer { c in
        c.saveGState()
        cam.apply(c)
        if s.dock { CatmanDock.drawDots(t, ctx: c) }
        for figure in s.near {
            if let glow = figure.glow { figure.draw(glow, ctx: c) }
        }
        c.restoreGState()
        if let farCam = s.farCam {
            c.saveGState()
            farCam.apply(c)
            for figure in s.far {
                if let glow = figure.glow { figure.draw(glow, ctx: c) }
            }
            c.restoreGState()
        }
        for draw in s.shine { draw(c) }
    }.blurred(s.nearBlur * 0.5)
    frame = shine.composited(over: frame)
    let rain = filmLayer { c in drawCatmanRain(s.rain, t: t, ctx: c) }.blurred(1.5)
    frame = rain.composited(over: frame)
    if !s.lens.isEmpty {
        let lens = filmLayer { c in
            for draw in s.lens { draw(c) }
        }.blurred(14)
        frame = lens.composited(over: frame)
    }

    frame = graded(frame, s.grade)
    let bloom = CIFilter.bloom()
    bloom.inputImage = frame.clampedToExtent()
    bloom.radius = 30
    bloom.intensity = 0.7
    frame = bloom.outputImage!.cropped(to: frame.extent)
    frame = grained(frame, amount: 0.09, t: t)
    filmContext.render(
        frame, toBitmap: ctx.data!, rowBytes: videoWidth * 4,
        bounds: CGRect(x: 0, y: 0, width: videoWidth, height: videoHeight), format: .RGBA8, colorSpace: filmSpace)

    let full = CGRect(x: 0, y: 0, width: width, height: height)
    let centre = CGPoint(x: width / 2, y: height / 2)
    ctx.drawRadialGradient(
        vignette, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: 1000,
        options: [.drawsAfterEndLocation])
    if s.red > 0 {
        ctx.saveGState()
        ctx.setBlendMode(.multiply)
        ctx.setFillColor(CGColor(srgbRed: 1, green: 1 - 0.85 * s.red, blue: 1 - 0.85 * s.red, alpha: 1))
        ctx.fill(full)
        ctx.restoreGState()
    }
    if s.white > 0 {
        ctx.setFillColor(CGColor(gray: 1, alpha: s.white))
        ctx.fill(full)
    }
    ctx.setFillColor(CGColor(gray: 0, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: catmanBars))
    ctx.fill(CGRect(x: 0, y: height - catmanBars, width: width, height: catmanBars))
    for draw in s.overlays { draw(ctx) }
}

// MARK: - Light and weather over time

func catmanFlash(_ t: Double) -> Double {
    CatmanCue.strikes.map { strike -> Double in
        let u = t - strike.at
        guard u >= 0 else { return 0 }
        let shape = u < 0.05 ? 1 : u < 0.09 ? 0.25 : u < 0.14 ? 0.85 : 0.85 * exp(-(u - 0.14) * 7)
        return shape * strike.strength
    }.max() ?? 0
}

/// The calico's warm light: full, then shrinking as ginger closes in, and back once he is gone and she rolls over.
func catmanPool(_ t: Double) -> Double {
    if t < CatmanCue.behind + 0.5 { return 150 }
    if t < CatmanCue.rollOver + 0.3 { return lerp(150, 60, easeInOut(clamp01((t - CatmanCue.behind - 0.5) / 2))) }
    return lerp(60, 175, easeInOut(clamp01((t - CatmanCue.rollOver - 0.3) / 2.2)))
}

/// The calico asleep facing right, her back to ginger, breathing slowly.
func catmanCalico(_ t: Double) -> Figure {
    let breath = Int(t / 1.6) % 2
    return Figure(name: "cat-calico-sleep-\(breath)", x: CatmanPlace.calico, flipped: true)
}

/// Ginger prowling along the Dock, a step every 0.45 seconds.
func catmanProwler(_ t: Double, x: Double? = nil) -> Figure {
    let frame = Int(t / 0.45) % 4
    return Figure(
        name: "catman-ginger-prowl-\(frame)", x: x ?? catmanGingerX(t), glow: "catman-ginger-prowl-\(frame)-glow")
}

/// Catman's cape, billowing whether or not there is any wind, a frame every 0.16 seconds.
func catmanCape(_ kind: String, _ t: Double) -> String {
    "catman-cape-\(kind)-\(Int(t / 0.16) % 4)"
}

// MARK: - The edit

func catmanShot(_ t: Double) -> NightShot {
    let c = CatmanCue.self
    switch t {
    case ..<c.wide: return catmanEyeShot(t)
    case ..<c.calicoEye: return catmanWide(t, ginger: true)
    case ..<c.pov: return catmanCalicoEye(t, from: c.calicoEye, px: 26)
    case ..<c.lightning: return catmanPOVShot(t)
    case ..<c.stir: return catmanLightningShot(t)
    case ..<c.close: return catmanStirShot(t)
    case ..<c.gone: return catmanCloseShot(t)
    case ..<c.behind: return catmanWide(t, ginger: false)
    case ..<c.cuts: return catmanBehindShot(t)
    case ..<c.pawUp: return catmanCutsShot(t)
    case ..<c.pawDown: return catmanPawUpShot(t)
    case ..<c.fight: return catmanTackleShot(t)
    case ..<c.legsIt: return catmanFightShot(t)
    case ..<c.reveal: return catmanLegsItShot(t)
    case ..<c.signal: return catmanGuardShot(t)
    default: return catmanSignalShot(t)
    }
}

// MARK: - The stalk

/// 0 s: one enormous green eye, with the calico asleep in it. It blinks once, slowly, and narrows.
func catmanEyeShot(_ t: Double) -> NightShot {
    var s = NightShot()
    s.sky = false
    s.dock = false
    s.ambient = (0.2, 0.22, 0.32)
    s.pool = 0
    s.rain = 0.25
    let u = t - CatmanCue.blink
    let state =
        u >= 0 && u < 0.12
        ? "half"
        : u >= 0.12 && u < 0.3
            ? "shut"
            : u >= 0.3 && u < 0.42
                ? "half"
                : t >= CatmanCue.narrow + 0.15 ? "narrow" : t >= CatmanCue.narrow ? "half" : "open"
    let eye = Art(name: "catman-eye-\(state)", centre: CGPoint(x: 540, y: 960), px: 26 + t * 0.6)
    s.art = [eye]
    if state != "shut" {
        s.shine = [
            { c in eye.draw("catman-eye-\(state)-glow", ctx: c) },
            { c in catmanReflection(eye, alpha: state == "open" ? 0.85 : 0.6, ctx: c) },
        ]
    }
    return s
}

/// The calico, tiny and glowing, reflected in the middle of an eye.
func catmanReflection(_ eye: Art, alpha: Double, ctx: CGContext) {
    let middle = eye.point(27, 26)
    let px = eye.px / 5.5
    let size = 32 * px
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.interpolationQuality = .none
    drawImage(
        sprite("cat-calico-sleep-0"),
        in: CGRect(x: middle.x - size / 2, y: middle.y - size * 0.62, width: size, height: size), flipped: true,
        ctx: ctx)
    // Her warm light round her, faint.
    ctx.setBlendMode(.plusLighter)
    ctx.setAlpha(alpha * 0.35)
    ctx.drawRadialGradient(
        warmLight, startCenter: middle, startRadius: 0, endCenter: middle, endRadius: size * 0.7, options: [])
    ctx.restoreGState()
}

/// The wide shot: the calico in her light, and far off in the dark, two green eyes. Later, nothing where they were.
func catmanWide(_ t: Double, ginger: Bool) -> NightShot {
    var s = NightShot()
    let start = ginger ? CatmanCue.wide : CatmanCue.gone
    // Once he has gone, the same framing as the first lightning, so the empty Trash matches the shape on it.
    s.cam =
        ginger
        ? NightCam(x: 175, y: ground - 70, scale: 1.6 + 0.04 * (t - start))
        : NightCam(x: 150, y: ground - 90, scale: 1.3 + 0.02 * (t - start))
    s.ambient = (0.035, 0.045, 0.08)
    s.near = [catmanCalico(t)]
    if ginger { s.near.insert(catmanProwler(t), at: 0) }
    let flash = catmanFlash(t)
    s.skyFlash = flash
    s.rim = flash * 0.8
    if t >= CatmanCue.lightningAgain && t < CatmanCue.lightningAgain + 0.12 { s.bolt = 2 }
    return s
}

/// The calico's eye, shut, framed like the opening eye, with a "z" drifting past.
func catmanCalicoEye(_ t: Double, from: Double, px: Double) -> NightShot {
    var s = NightShot()
    s.sky = false
    s.dock = false
    s.pool = 0
    s.ambient = (0.62, 0.48, 0.38)
    s.rain = 0.2
    let age = t - from
    s.art = [Art(name: "catman-eye-calico", centre: CGPoint(x: 540, y: 960), px: px + age * 0.5)]
    let z = Art(
        name: "cat-effect-sleep-1", centre: CGPoint(x: 380 + 260 * age, y: 900 - 160 * age + 20 * sin(age * 4)),
        px: 16, alpha: clamp01(age / 0.3) * clamp01((2 - age) / 0.4))
    s.shine = [{ c in z.draw(ctx: c) }]
    return s
}

/// Through ginger's eyes: low on the Dock, gliding towards her. The running dots go out as he passes.
func catmanPOVShot(_ t: Double) -> NightShot {
    var s = NightShot()
    let u = (t - CatmanCue.pov) / (CatmanCue.lightning - CatmanCue.pov)
    let x = lerp(CatmanPOV.from, CatmanPOV.to, u)
    s.cam = NightCam(x: x + 150, y: ground - 34 + 3 * sin(t * 2.2), scale: 2.7)
    s.ambient = (0.06, 0.075, 0.13)
    s.near = [catmanCalico(t)]
    s.lens = [
        { c in
            // The tips of his whiskers, close to the lens.
            c.setStrokeColor(CGColor(srgbRed: 0.55, green: 0.5, blue: 0.46, alpha: 0.35))
            c.setLineWidth(6)
            for side in [-1.0, 1.0] {
                for k in 0..<2 {
                    let start = CGPoint(x: width / 2 + side * 620, y: 1500 + 60 * Double(k))
                    c.move(to: start)
                    c.addQuadCurve(
                        to: CGPoint(x: width / 2 + side * (250 - 50 * Double(k)), y: 1420 + 40 * Double(k)),
                        control: CGPoint(x: width / 2 + side * 420, y: 1400 + 50 * Double(k)))
                    c.strokePath()
                }
            }
        }
    ]
    return s
}

/// 12 s: one wide flash shows everything: the calico asleep, ginger halfway there, and on the Trash, for that
/// moment, a shape with ears a little too tall.
func catmanLightningShot(_ t: Double) -> NightShot {
    var s = NightShot()
    s.cam = NightCam(x: 150, y: ground - 90, scale: 1.3)
    s.ambient = (0.03, 0.04, 0.07)
    let flash = catmanFlash(t)
    s.skyFlash = flash
    s.rim = flash
    s.near = [catmanProwler(CatmanCue.lightning), catmanCalico(t)]
    if t < CatmanCue.lightning + 0.32 {
        s.near.append(Figure(name: catmanCape("front", t), x: CatmanPlace.perch, padded: true))
        s.near.append(Figure(name: "catman-sit", x: CatmanPlace.perch, padded: true))
    }
    if t < CatmanCue.lightning + 0.12 { s.bolt = 1 }
    return s
}

/// 14 s: her ear twitches. Ginger freezes, a paw in the air. She sighs and settles.
func catmanStirShot(_ t: Double) -> NightShot {
    var s = NightShot()
    s.cam = NightCam(x: 150, y: ground - 55, scale: 2.4)
    s.ambient = (0.05, 0.06, 0.11)
    let x = catmanGingerX(t)
    var ginger = catmanProwler(t, x: x)
    if t >= CatmanCue.twitch {
        ginger = Figure(name: "catman-ginger-freeze", x: x, glow: "catman-ginger-freeze-glow")
    }
    var calico = catmanCalico(t)
    let u = t - CatmanCue.twitch
    if (u >= 0 && u < 0.12) || (u >= 0.24 && u < 0.34) {
        calico.name = "catman-calico-twitch"
    }
    let sigh = t - CatmanCue.sigh
    if sigh >= 0 && sigh < 0.5 {
        calico.name = "cat-calico-sleep-1"
        let swell = sin(.pi * sigh / 0.5)
        calico.squash = (1 + 0.03 * swell, 1 + 0.05 * swell)
    }
    s.near = [ginger, calico]
    return s
}

/// 16.5 s: close on ginger. His eyes slide back to her, and he grins, slowly.
func catmanCloseShot(_ t: Double) -> NightShot {
    var s = NightShot()
    let x = catmanGingerX(t)
    let age = t - CatmanCue.close
    s.cam = NightCam(x: x + 70, y: ground - 52, scale: 6.6 + 0.25 * age)
    s.ambient = (0.07, 0.08, 0.14)
    s.pool = 230
    s.poolStrength = 0.8
    let name =
        t >= CatmanCue.grin + 1.2
        ? "grin-3"
        : t >= CatmanCue.grin + 0.6
            ? "grin-2"
            : t >= CatmanCue.grin
                ? "grin-1"
                : t >= CatmanCue.slideBack ? "freeze-back" : "freeze-away"
    s.near = [Figure(name: "catman-ginger-\(name)", x: x, glow: "catman-ginger-\(name)-glow")]
    s.dockBlur = 6
    return s
}

/// 23 s: the calico sharp at the front. Behind her, out of focus, something huge rises, and her light shrinks.
func catmanBehindShot(_ t: Double) -> NightShot {
    var s = NightShot()
    let age = t - CatmanCue.behind
    let face = CatmanPlace.calicoFace
    s.cam = NightCam(x: face.x - 30, y: face.y - 60 + 6 * age, scale: 5.2 + 0.15 * age)
    s.ambient = (0.06, 0.07, 0.12)
    s.pool = catmanPool(t)
    s.near = [catmanCalico(t)]
    let rise = easeOut(clamp01(age / 1.8))
    s.farCam = NightCam(x: 64, y: ground - 70, scale: 8.5)
    s.far = [
        Figure(
            name: "catman-ginger-rear", x: 0, lift: lerp(-170, 0, rise), glow: "catman-ginger-rear-glow")
    ]
    s.farBlur = 16
    s.dockBlur = 3
    return s
}

/// 26 s: the fast cuts, each shorter and tighter, every one on a heartbeat.
func catmanCutsShot(_ t: Double) -> NightShot {
    let times = CatmanCue.cutTimes
    let index = (times.lastIndex { $0 <= t }) ?? 0
    let from = times[index]
    let age = t - from
    let middle = CGPoint(x: 540, y: 960)
    var s = NightShot()
    s.sky = false
    s.dock = false
    s.pool = 0
    s.ambient = (0.3, 0.33, 0.46)
    s.rain = 0.3
    // Each cut punches in a little as it lands.
    let punchIn = 1 + 0.06 * exp(-age * 12)
    func eyes(_ name: String, px: Double) {
        let art = Art(name: name, centre: middle, px: px * punchIn)
        s.art = [art]
        s.shine = [{ c in art.draw("\(name)-glow", ctx: c) }]
    }
    switch index {
    case 0: eyes("catman-eyes-narrow", px: 17 + age * 2)
    case 1:
        let claws = min(4, age / 0.6 * 4.6)
        let name = "catman-claws-\(catmanClawFrame(claws))"
        s.art = [Art(name: name, centre: CGPoint(x: 540, y: 880), px: 22 * punchIn)]
    case 2: return catmanCalicoEye(t, from: from, px: 26 * punchIn)
    case 3: eyes("catman-eyes-wide", px: 24 + age * 4)
    case 4:
        s.art = [Art(name: "catman-teeth", centre: middle, px: 36 * punchIn)]
        s.ambient = (0.22, 0.22, 0.28)
    case 5: return catmanCalicoEye(t, from: from - 0.8, px: 31 * punchIn)
    case 6: eyes("catman-eye-narrow", px: 36 * punchIn)
    case 7: s.art = [Art(name: "catman-claws-4", centre: CGPoint(x: 540, y: 860), px: 27 * punchIn)]
    default:
        let eye = Art(name: "catman-eye-open", centre: middle, px: 32 * punchIn)
        s.art = [eye]
        s.shine = [
            { c in eye.draw("catman-eye-open-glow", ctx: c) },
            { c in catmanReflection(eye, alpha: 0.9, ctx: c) },
        ]
    }
    return s
}

/// The claw sprite nearest a number of claws out, from the whole and half steps drawn.
func catmanClawFrame(_ claws: Double) -> String {
    let half = (claws * 2).rounded(.down) / 2
    return half == half.rounded() ? String(Int(half)) : String(half)
}

/// 30 s: up from her peaceful face to the claws over her. The camera stops dead on them, a red flash, and a long
/// hold.
func catmanPawUpShot(_ t: Double) -> NightShot {
    var s = NightShot()
    let face = CatmanPlace.calicoFace
    let u = clamp01((t - CatmanCue.pawUp) / (CatmanCue.red - CatmanCue.pawUp))
    // Gathering speed, then no easing at all at the end: it stops dead.
    let tilt = u * u * (1.6 - 0.6 * u)
    s.cam = NightCam(x: face.x - 20, y: lerp(face.y - 10, face.y - 150, tilt), scale: 5.4)
    s.ambient = (0.07, 0.08, 0.13)
    s.pool = catmanPool(t)
    var calico = catmanCalico(t)
    let breath = t - CatmanCue.breath
    if breath >= 0 && breath < 0.6 {
        calico.name = "cat-calico-sleep-1"
        calico.squash = (1, 1 + 0.03 * sin(.pi * breath / 0.6))
    }
    s.near = [calico]
    s.nearExtras = [
        { c in
            c.interpolationQuality = .none
            drawImage(
                sprite("catman-claws-4"), in: CGRect(x: face.x - 112, y: face.y - 262, width: 192, height: 176),
                ctx: c)
        }
    ]
    s.frontFlash = t >= CatmanCue.red ? 0.25 * exp(-(t - CatmanCue.red) * 1.5) : 0
    s.red = t >= CatmanCue.red ? 0.75 * exp(-(t - CatmanCue.red) * 1.6) : 0
    s.rain = 0.6
    return s
}

// MARK: - The twist

/// 34 s: the paw comes down in slow motion. A black blur with a cape slams into ginger, and the frame freezes.
func catmanTackleShot(_ t: Double) -> NightShot {
    let c = CatmanCue.self
    let frozen = t >= c.freeze
    let now = min(t, c.freeze)
    var s = NightShot()
    let push = clamp01((now - c.pawDown) / (c.tackle - c.pawDown))
    s.cam = NightCam(x: 222, y: ground - 100, scale: 3.1 + 0.4 * push + punch(now, c.tackle, 0.5))
    // The freeze is a still lit by the lightning, so both coats read in full colour.
    s.ambient = frozen ? (0.4, 0.38, 0.42) : (0.06, 0.07, 0.12)
    s.pool = catmanPool(t)
    s.shake = frozen ? 0 : shake(now, c.tackle, 30)
    let flash = catmanFlash(now)
    s.frontFlash = frozen ? 0.15 : flash * 0.6
    s.rim = 0
    s.skyFlash = frozen ? 0.5 : flash
    s.rain = 1
    var ginger: Figure
    if now < c.tackle {
        let frame = now < c.tackle - 0.4 ? "catman-ginger-rear" : "cat-ginger-swat-right-2"
        ginger = Figure(
            name: frame, x: CatmanPlace.strike, lift: 6 * (1 - push),
            glow: frame == "catman-ginger-rear" ? "catman-ginger-rear-glow" : nil)
    } else {
        let knock = easeOut(clamp01((now - c.tackle) / 0.15))
        ginger = Figure(name: "catman-ginger-squashed", x: CatmanPlace.strike - 14 * knock, lift: 4 * knock)
    }
    s.near = [ginger, catmanCalico(now)]
    if now >= c.tackle {
        // From off to the right, flat out, faster than anything yet, into ginger's face.
        let u = easeOut(clamp01((now - c.tackle) / 0.12))
        let x = lerp(560, CatmanPlace.strike + 84, u)
        let catman = Figure(name: "catman-tackle", x: x, lift: 26, flipped: true, padded: true)
        let cape = Figure(name: catmanCape("fly", now), x: x, lift: 26, flipped: true, padded: true)
        if !frozen && u < 1 {
            for (i, trail) in [60.0, 130, 210].enumerated() {
                var ghost = catman
                ghost.x += trail
                ghost.alpha = 0.35 - 0.1 * Double(i)
                s.near.append(ghost)
            }
        }
        s.near += [cape, catman]
        // Fur and dust hanging in the air round them.
        let age = now - c.tackle
        s.nearExtras = [
            { ctx in
                for i in 0..<26 {
                    let angle = Double.pi * 2 * hash(i * 13 + 1)
                    let speed = 60 + 140 * hash(i * 7 + 2)
                    let p = CGPoint(
                        x: CatmanPlace.strike + 100 + cos(angle) * speed * age * 3,
                        y: ground - 92 + sin(angle) * speed * age * 3)
                    let fur = i % 3 == 0
                    ctx.setFillColor(
                        fur
                            ? CGColor(srgbRed: 0.98, green: 0.7, blue: 0.4, alpha: 1)
                            : CGColor(srgbRed: 0.75, green: 0.72, blue: 0.78, alpha: 0.8))
                    ctx.fill(CGRect(x: p.x, y: p.y, width: spritePixel, height: spritePixel * (fur ? 2 : 1)))
                }
            }
        ]
    }
    if t >= c.plotTwist {
        s.overlays = [{ ctx in catmanPlotTwist(t, ctx: ctx) }]
    }
    return s
}

let catmanPlotTwistLabel = PixelCaptions(
    [(CatmanCue.plotTwist, "*PLOT TWIST!*"), (CatmanCue.fight - 0.15, "")], hits: [], impacts: [CatmanCue.plotTwist])

/// The pixel label, slammed in across the edge of the top bar.
func catmanPlotTwist(_ t: Double, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: width / 2, y: catmanBars + 10)
    ctx.scaleBy(x: 1.5, y: 1.5)
    ctx.translateBy(x: -width / 2, y: -(PixelCaptions.top + 58))
    catmanPlotTwistLabel.draw(t, ctx: ctx)
    ctx.restoreGState()
}

// MARK: - The fight

/// 38 s: one unbroken shot. The calico sharp at the front, and behind her, lit only by lightning, Catman batters
/// ginger. A tuft of fur lands on her nose. She does not wake.
func catmanFightShot(_ t: Double) -> NightShot {
    var s = NightShot()
    let face = CatmanPlace.calicoFace
    s.cam = NightCam(x: face.x - 40, y: face.y - 70, scale: 4.6)
    s.ambient = (0.1, 0.11, 0.16)
    s.pool = catmanPool(t)
    s.near = [catmanCalico(t)]
    let flash = catmanFlash(t)
    s.skyFlash = flash
    s.rim = flash * 0.5
    s.frontFlash = flash * 0.2
    s.farFlash = 0.22 + flash * 0.6
    let frame = Int(t / 0.08)
    let jolt = CGPoint(x: 10 * (hash(frame) - 0.5), y: 8 * (hash(frame + 3) - 0.5))
    s.farCam = NightCam(x: 64 + jolt.x, y: ground - 80 + jolt.y, scale: 4)
    s.far = [Figure(name: "catman-fight-\(frame % 4)", x: 0, lift: -10, padded: true)]
    s.farBlur = 4
    s.dockBlur = 2
    // The tuft: drifting down from the fight, side to side, onto her nose.
    let tuftFrom = CatmanCue.tuft - 2.4
    if t >= tuftFrom {
        let u = clamp01((t - tuftFrom) / 2.4)
        let nose = CGPoint(x: CatmanPlace.calicoFace.x + 6, y: CatmanPlace.calicoFace.y + 2)
        let x = lerp(nose.x - 40, nose.x, u) + 14 * sin(u * 9) * (1 - u)
        let y = lerp(nose.y - 170, nose.y, easeOut(u))
        s.nearExtras = [
            { c in
                let p = spritePixel * 0.75
                let light = CGColor(srgbRed: 0.96, green: 0.6, blue: 0.28, alpha: 1)
                let mid = CGColor(srgbRed: 0.86, green: 0.45, blue: 0.16, alpha: 1)
                let dark = CGColor(srgbRed: 0.55, green: 0.24, blue: 0.08, alpha: 1)
                for (dx, dy, colour) in [
                    (0.0, 0.0, light), (1, 0, mid), (-1, 1, mid), (1, -1, dark), (2, -1, light), (-2, 1, dark),
                    (0, 1, dark),
                ] {
                    c.setFillColor(colour)
                    c.fill(CGRect(x: x + dx * p, y: y + dy * p - p, width: p, height: p))
                }
            }
        ]
    }
    return s
}

/// 45 s: the cloud clears. Ginger stares at Catman, turns, scrabbles on the spot and bolts off to the left. Something
/// crashes off screen, and the dust settles.
func catmanLegsItShot(_ t: Double) -> NightShot {
    var s = NightShot()
    let c = CatmanCue.self
    let age = t - c.legsIt
    let cam = NightCam(x: 212, y: ground - 70, scale: 2.2)
    s.cam = cam
    s.ambient = (0.18, 0.18, 0.25)
    s.pool = catmanPool(t)
    s.shake = shake(t, c.crash, 10)
    let hero = CatmanPlace.watch - 40
    s.near = [
        Figure(name: catmanCape("front", t), x: hero, padded: true),
        Figure(name: "catman-sit", x: hero, padded: true),
        catmanCalico(t),
    ]
    if age < 0.3 {
        s.near.append(
            Figure(name: "catman-fight-\(Int(t / 0.08) % 4)", x: hero, lift: -10, padded: true, alpha: 1 - age / 0.3))
    }
    // Ginger: frozen wide-eyed, then legs spinning on the spot, then gone.
    let from = -18.0
    if t < c.scrabble {
        s.near.append(Figure(name: "catman-ginger-freeze", x: from, glow: "catman-ginger-freeze-glow"))
    } else if t < c.bolt + 0.5 {
        let run = clamp01((t - c.bolt) / 0.5)
        let x = from - 300 * easeIn(run) + (t < c.bolt ? 3 * sin(t * 90) : 0)
        s.near.append(Figure(name: "cat-ginger-walk-\(Int(t / 0.03) % 4)", x: x, lift: 1, flipped: true))
    }
    // Dust: kicked up behind his feet as they spin, then hanging in the empty frame, then a puff off the left edge
    // when he hits something.
    s.shine = [
        { ctx in
            ctx.saveGState()
            cam.apply(ctx)
            for i in 0..<40 {
                let since = t - c.scrabble - 0.4 * hash(i * 7)
                guard since > 0 else { continue }
                let x = from + 100 + 30 * hash(i * 3 + 1) + since * (40 + 60 * hash(i * 3 + 2)) - 260 * hash(i * 13)
                let y = ground - 4 - 70 * hash(i * 3) * (1 - exp(-since * 3)) + 6 * sin(t * 1.5 + Double(i))
                let alpha = 0.6 * exp(-since * 0.6) * (0.4 + 0.6 * hash(i * 11))
                ctx.setFillColor(CGColor(srgbRed: 0.62, green: 0.6, blue: 0.68, alpha: alpha))
                ctx.fill(CGRect(x: x, y: y, width: spritePixel, height: spritePixel))
            }
            let crash = t - c.crash
            if crash > 0 {
                for i in 0..<24 {
                    let x = -130 + crash * (30 + 80 * hash(i * 5 + 1))
                    let y = ground - 10 - 100 * hash(i * 5 + 2) * (1 - exp(-crash * 4))
                    let alpha = 0.7 * exp(-crash * 1.2) * (0.4 + 0.6 * hash(i * 5 + 3))
                    ctx.setFillColor(CGColor(srgbRed: 0.62, green: 0.6, blue: 0.68, alpha: alpha))
                    ctx.fill(CGRect(x: x, y: y, width: spritePixel * 1.5, height: spritePixel * 1.5))
                }
            }
            ctx.restoreGState()
        },
        { ctx in
            ctx.saveGState()
            cam.apply(ctx)
            var eyes = Figure(name: "catman-sit", x: hero, padded: true)
            eyes.alpha = 0.55 * clamp01(age / 0.3)
            eyes.draw("catman-sit-eyes", ctx: ctx)
            ctx.restoreGState()
        },
    ]
    return s
}

// MARK: - The protector

/// 48 s: Catman, from a very low angle, standing guard over her in two white frames of lightning. Then she stirs,
/// he freezes as ginger did, she rolls over, and when we look up he is gone.
func catmanGuardShot(_ t: Double) -> NightShot {
    let c = CatmanCue.self
    var s = NightShot()
    let age = t - c.reveal
    let face = CatmanPlace.calicoFace
    var cam = NightCam(x: CatmanPlace.watch + 110, y: ground - 112, scale: 4.3 - 0.03 * age)
    if t >= c.lookUp {
        let u = easeInOut(clamp01((t - c.lookUp) / 1.2))
        cam.y -= 300 * u
    }
    s.cam = cam
    s.ambient = (0.13, 0.14, 0.22)
    s.pool = catmanPool(t)
    s.poolStrength = 1
    let flash = catmanFlash(t)
    s.white = age < 2 / 30 ? 1 : 0
    s.skyFlash = flash
    s.rim = 0.35 + flash * 0.8
    s.frontFlash = age < 0.25 ? 0.7 * (1 - age / 0.25) : 0
    s.rain = 1.2

    // Catman: on guard, facing us, then turning to go, frozen mid-step, then gone.
    var catman: [Figure] = []
    var eyes: String? = nil
    let leaving = t >= c.leaving
    if t < c.lookUp {
        if !leaving {
            let lit = age < 0.25
            catman = [
                Figure(name: catmanCape("front", t), x: CatmanPlace.watch, padded: true),
                Figure(name: lit ? "catman-sit-lit" : "catman-sit", x: CatmanPlace.watch, padded: true),
            ]
            eyes = "catman-sit-eyes"
        } else {
            // A careful step towards the Trash, held while she stirs.
            let stepping = t < c.twitchAgain ? (t - c.leaving) : t >= c.rollOver + 0.6 ? (t - c.rollOver - 0.6) : 0
            let x = CatmanPlace.watch + 12 * min(stepping, 0.9) + (t >= c.rollOver + 0.6 ? 40 * stepping : 0)
            catman = [
                Figure(name: catmanCape("side", t), x: x, padded: true),
                Figure(name: "catman-freeze", x: x, padded: true),
            ]
            eyes = "catman-freeze-eyes"
        }
    }
    var calico = catmanCalico(t)
    let u = t - c.twitchAgain
    if (u >= 0 && u < 0.12) || (u >= 0.24 && u < 0.34) {
        calico.name = "catman-calico-twitch"
    }
    // Rolling over: squashed flat, turned, and springing back facing the other way.
    let roll = t - c.rollOver
    if roll >= 0 {
        calico.name = "cat-calico-sleep-\(Int(t / 1.6) % 2)"
        calico.flipped = roll < 0.12
        if roll < 0.3 {
            let squash = sin(.pi * roll / 0.3)
            calico.squash = (1 + 0.18 * squash, 1 - 0.3 * squash)
        }
    }
    s.near = catman + [calico]
    s.shine = []
    if let eyes, let body = catman.last {
        s.shine.append { ctx in
            ctx.saveGState()
            cam.apply(ctx)
            var glow = body
            glow.alpha = 0.55
            glow.draw(eyes, ctx: ctx)
            ctx.restoreGState()
        }
    }
    // Rain running off him: drips from his ears, cape and chin.
    if !catman.isEmpty && !leaving {
        let x = CatmanPlace.watch
        s.nearExtras = [
            { ctx in
                for (i, (dx, dy)) in [(-20.0, 150.0), (-6, 132), (30, 94), (94, 160), (110, 120), (52, 60)].enumerated()
                {
                    let fall = (t * 1.3 + hash(i)).truncatingRemainder(dividingBy: 1)
                    ctx.setFillColor(CGColor(srgbRed: 0.75, green: 0.85, blue: 1, alpha: 0.9 * (1 - fall)))
                    ctx.fill(
                        CGRect(
                            x: x + dx, y: ground - dy + fall * (dy - 4), width: spritePixel / 2,
                            height: spritePixel * 1.5))
                }
            }
        ]
    }
    // Looking up: the last of the cape slides out of the top of the frame.
    if t >= c.lookUp + 0.4 {
        let v = clamp01((t - c.lookUp - 0.4) / 1.1)
        let top = cam.y - (height / 2 - catmanBars) / cam.scale
        let cape = Figure(
            name: catmanCape("fly", t), x: face.x - 136 + 50 * v, lift: ground - top - 130 + 230 * easeIn(v),
            padded: true)
        s.near.insert(cape, at: 0)
        // A glimmer in the clouds behind, so the cape shows as a shape against the sky.
        s.skyFlash = max(s.skyFlash, 0.22 * (1 - v))
        s.rim = 1.4
    }
    return s
}

// MARK: - The cat signal

/// The middle of the cat signal on the clouds, in points.
let catmanSignalAt = CGPoint(x: 420, y: ground - 560)

/// 57 s: close on Catman's back, cape filling the frame. The camera rises and pulls away until he is tiny against
/// the stormy sky, with his signal on the clouds. He yawns. Then his name, in letters as big as the sky.
func catmanSignalShot(_ t: Double) -> NightShot {
    let c = CatmanCue.self
    var s = NightShot()
    let u = easeInOut(clamp01((t - c.signal - 0.3) / 6.2))
    let start = NightCam(x: CatmanPlace.perch + 64, y: ground - 70, scale: 8.5)
    let end = NightCam(x: 360, y: ground - 80, scale: 1.3)
    let cam = NightCam.mix(start, end, u)
    s.cam = cam
    s.ambient = (0.06, 0.07, 0.13)
    s.pool = catmanPool(t)
    s.clouds = 1
    s.skyFlash = 0.08 + catmanFlash(t)
    s.rim = 0.45
    s.rain = 0.6
    let yawning = t >= c.yawn && t < c.yawn + 1.1
    let back = yawning ? "catman-back-yawn" : "catman-back"
    let catman = Figure(name: back, x: CatmanPlace.perch, padded: true)
    s.near = [catmanCalico(t), Figure(name: catmanCape("back", t), x: CatmanPlace.perch, padded: true), catman]
    s.shine = [
        { ctx in
            ctx.saveGState()
            cam.apply(ctx)
            var glow = catman
            glow.alpha = 0.5
            glow.draw("\(back)-eyes", ctx: ctx)
            ctx.restoreGState()
        }
    ]
    s.skyArt = [{ ctx in catmanDrawSignal(cam: cam, t: t, ctx: ctx) }]
    if t >= c.title {
        s.skyArt.append { ctx in catmanTitle(t, cam: cam, ctx: ctx) }
    }
    if t >= c.nap {
        s.overlays = [{ ctx in catmanNapLine(t, ctx: ctx) }]
    }
    return s
}

/// The cat signal: a circle of light on the clouds with his masked head in it, tall ears and all.
func catmanDrawSignal(cam: NightCam, t: Double, ctx: CGContext) {
    let skyCam = cam.parallax(3, anchor: CatmanPlace.pool)
    let middle = skyCam.onScreen(catmanSignalAt)
    let r = 170 * skyCam.scale
    let on = clamp01((t - CatmanCue.signal - 1.2) / 0.8)
    guard on > 0 else { return }
    ctx.saveGState()
    ctx.setAlpha(on * (0.9 + 0.05 * sin(t * 7)))
    // The beam up from below, faint.
    ctx.setFillColor(CGColor(srgbRed: 1, green: 0.95, blue: 0.75, alpha: 0.08))
    ctx.move(to: CGPoint(x: middle.x + 220, y: height))
    ctx.addLine(to: CGPoint(x: middle.x - r * 0.9, y: middle.y))
    ctx.addLine(to: CGPoint(x: middle.x + r * 0.9, y: middle.y))
    ctx.fillPath()
    let glow = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [
            CGColor(srgbRed: 1, green: 0.96, blue: 0.78, alpha: 0.95),
            CGColor(srgbRed: 1, green: 0.92, blue: 0.68, alpha: 0.8),
            CGColor(srgbRed: 1, green: 0.9, blue: 0.6, alpha: 0),
        ] as CFArray, locations: [0, 0.82, 1])!
    ctx.drawRadialGradient(
        glow, startCenter: middle, startRadius: 0, endCenter: middle, endRadius: r, options: [])
    let head = sprite("catman-signal")
    let px = r * 1.5 / Double(head.width)
    ctx.interpolationQuality = .none
    drawImage(
        head,
        in: CGRect(
            x: middle.x - Double(head.width) * px / 2, y: middle.y - Double(head.height) * px * 0.62,
            width: Double(head.width) * px, height: Double(head.height) * px), ctx: ctx)
    ctx.restoreGState()
}

/// CATMAN, enormous, in the sky behind him, slammed in. His ears overlap the bottom of the letters.
func catmanTitle(_ t: Double, cam: NightCam, ctx: CGContext) {
    let age = t - CatmanCue.title
    let text = "CATMAN"
    let px = 22.0
    let textWidth = pixelTextWidth(text, px: px)
    let ears = cam.onScreen(CGPoint(x: CatmanPlace.perch + 64, y: ground - 140))
    let bottom = ears.y + 18
    let top = bottom - 7 * px
    let scale = age < 0.08 ? 1.35 : lerp(1.35, 1, easeOutBack(clamp01((age - 0.08) / 0.25)))
    ctx.saveGState()
    ctx.translateBy(x: width / 2, y: (top + bottom) / 2)
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: -width / 2, y: -(top + bottom) / 2)
    let origin = CGPoint(x: width / 2 - textWidth / 2, y: top)
    let edge = CGColor(srgbRed: 168 / 255, green: 214 / 255, blue: 1, alpha: 1)
    let slate = CGColor(srgbRed: 64 / 255, green: 84 / 255, blue: 140 / 255, alpha: 1)
    ctx.setShadow(offset: .zero, blur: 40, color: CGColor(srgbRed: 0.6, green: 0.8, blue: 1, alpha: 0.6))
    for (dx, dy) in [(-1.0, 0.0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)] {
        drawPixelText(text, at: CGPoint(x: origin.x + dx * 6, y: origin.y + dy * 6), px: px, colour: edge, ctx: ctx)
    }
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    drawPixelText(text, at: origin, px: px, colour: slate, ctx: ctx)
    ctx.restoreGState()
}

/// The promise, small, under him.
func catmanNapLine(_ t: Double, ctx: CGContext) {
    let text = "will return after a nap"
    let px = 4.0
    let textWidth = pixelTextWidth(text, px: px)
    ctx.saveGState()
    ctx.setAlpha(clamp01((t - CatmanCue.nap) / 0.4))
    drawPixelText(
        text, at: CGPoint(x: width / 2 - textWidth / 2, y: 1200), px: px,
        colour: CGColor(srgbRed: 1, green: 243 / 255, blue: 226 / 255, alpha: 0.9), ctx: ctx)
    ctx.restoreGState()
}

#endif

#if SOUND

// MARK: - Music

/// The film's own instruments, loaded once.
enum CatmanSound {
    /// The music box: a glockenspiel, played sour. Its files end in the note, so `Instrument` cannot read them.
    static let glock: [Sample] = ["G4", "C5", "G5", "C6", "G6", "C7"].map { name in
        let (samples, rate) = readWAV(samplesRoot.appendingPathComponent("Percussion/Glock/glock_medium_\(name).wav"))
        return Sample(samples: samples, rate: rate, note: noteInName(name, octaves: 0)!)
    }
    static let violas = Instrument("Strings/Viola Section/susvib", layer: "_v1_1", octaves: 1)
    static let scrape = Instrument(file: "Percussion/gongscrape_mf.wav")
}

/// The real silences: no music at all, reverb included. Her ear twitches, the claws hang over her, the freeze, ginger
/// runs, and she stirs again.
let catmanSilences: [(from: Double, until: Double)] = [
    (CatmanCue.twitch, CatmanCue.slideBack), (CatmanCue.pawUp, CatmanCue.tackle), (CatmanCue.freeze, CatmanCue.fight),
    (CatmanCue.legsIt, CatmanCue.reveal), (CatmanCue.twitchAgain, CatmanCue.signal),
]

/// 0 in a silence and 1 outside, with a 5 millisecond fade each side so the cut does not click.
func catmanMusicGate(_ t: Double) -> Double {
    catmanSilences.reduce(1) { gate, silence in
        let g =
            t < silence.from
            ? clamp01((silence.from - t) / 0.005) : t < silence.until ? 0 : clamp01((t - silence.until) / 0.005)
        return gate * g
    }
}

/// A repeatable random number from 0 to 1.
func catmanRandom(_ n: Int) -> Double {
    let x = sin(Double(n) * 12.9898 + 4.1414) * 43_758.5453
    return x - x.rounded(.down)
}

/// A bar of the theme's tune as notes: when each starts, from `at` with `step` seconds a half-beat, and how long it
/// lasts.
func catmanTune(_ bar: [Int?], at: Double, step: Double) -> [(at: Double, note: Int, length: Double)] {
    bar.indices.compactMap { i in
        guard let note = bar[i] else { return nil }
        let next = (i + 1..<bar.count).first { bar[$0] != nil } ?? bar.count
        return (at + Double(i) * step, note, Double(next - i) * step)
    }
}

/// Plays `note` `cents` out of tune, its pitch wobbling like a worn music box's.
func catmanSour(
    _ notes: [Sample], _ note: Int, cents: Double, at: Double, length: Double, gain: Double, wobble: Double = 0.003,
    into track: Track
) {
    let sample = notes.min { abs($0.note - note) < abs($1.note - note) }!
    let speed = pow(2, (Double(note - sample.note) + cents / 100) / 12) * sample.rate
    var position = 0.0
    track.add(at: at, length: length, gain: gain) { u in
        position += speed * (1 + wobble * sin(2 * .pi * 4.5 * u)) / sampleRate
        return sample.at(position) * min(1, (length - u) / 0.08)
    }
}

/// The film's score, in real instruments: a drone and a sour music box for the stalk, the theme's missing last note
/// as the tackle, the theme in full for the fight, and on a low cello for Catman.
func catmanScore(_ parts: Set<Part>) -> Track {
    let c = CatmanCue.self
    let track = Track(seconds: c.end)
    if parts.contains(.bass) {
        catmanDrone(from: 0, until: c.pawUp, into: track)
        // One low cello note with the first lightning: G flat, a semitone over the drone.
        Orchestra.cellosLoud.play(
            42, at: c.lightning, length: 2.3, gain: 0.25, release: 0.5, attack: 0.06, from: 0.1, into: track)
    }
    if parts.contains(.melody) { catmanMusicBox(into: track) }
    if parts.contains(.drums) { catmanHeartbeat(into: track) }
    if parts.contains(.chords) { catmanClimb(into: track) }
    catmanHit(at: c.tackle, length: c.freeze - c.tackle, release: 0.01, parts, into: track)
    catmanFight(parts, into: track)
    catmanGuardTheme(parts, into: track)
    catmanSignalTheme(parts, into: track)
    catmanHit(at: c.title, length: 1.6, release: 2.2, parts, into: track)

    let mixed = reverb(track, wet: 0.4, length: c.end)
    // Recorded instruments come out quieter than the chiptune's waves, which the mix is set for.
    for i in mixed.samples.indices {
        mixed.samples[i] *= Float(2.2 * catmanMusicGate(Double(i) / sampleRate))
    }
    return mixed
}

/// The drone: F in the cellos, with B, the tritone, in the violas. It never changes chord. Each bow is taken again
/// every 4.5 seconds and fades into the next.
func catmanDrone(from: Double, until: Double, into track: Track) {
    let o = Orchestra.self
    var at = from
    while at < until {
        let first = at == from
        for (instrument, note, gain) in [(o.cellos, 41, 0.75), (o.cellos, 53, 0.5), (CatmanSound.violas, 59, 0.14)] {
            instrument.play(
                note, at: at, length: 5, gain: gain, release: 1.4, attack: first ? 0.05 : 1.4, from: 0.4, into: track)
        }
        at += 4.5
    }
}

/// The theme on the music box, an octave up, with every C, the tune's 5th, turned to B, a tritone off. It plays slow
/// until her ear twitches, then comes back as he rises behind her and stops one note short of the end.
func catmanMusicBox(into track: Track) {
    let c = CatmanCue.self
    let box = CatmanSound.glock
    func sour(_ note: Int) -> Int { note % 12 == 0 ? note - 1 : note }
    // The sour note as his eye narrows.
    catmanSour(box, 83, cents: -35, at: c.narrow, length: 1.6, gain: 6, into: track)
    var notes: [(at: Double, note: Int, length: Double)] = []
    for bar in 0..<4 {
        notes += catmanTune(Score.melody[bar], at: c.wide + Double(bar) * 3.6, step: 0.45).filter { $0.at < c.twitch }
    }
    for bar in 2..<4 {
        notes += catmanTune(Score.melody[bar], at: c.behind + Double(bar - 2) * 4, step: 0.5).filter {
            $0.at < c.pawUp - 0.1
        }
    }
    for (i, note) in notes.enumerated() {
        let cents = -40 + 60 * catmanRandom(i)
        catmanSour(box, sour(note.note) + 12, cents: cents, at: note.at, length: 1.4, gain: 5, into: track)
    }
}

/// The heartbeat: slow through the stalk, quicker as he rises behind her, then on every fast cut.
func catmanHeartbeat(into track: Track) {
    let c = CatmanCue.self
    var beats = Array(stride(from: c.wide, to: c.twitch, by: 1.0))
    beats += [18, 18.9, 19.8, 20.6, 21.4, 22.2, 23, 23.75, 24.5, 25.25]
    beats += c.cutTimes
    for at in beats {
        let gain = at < c.behind ? 0.45 : at < c.cuts ? 0.7 : 1
        for (offset, beat) in [(0.0, 1.0), (0.16, 0.6)] {
            Orchestra.bassDrum.play(0, at: at + offset, length: 0.35, gain: 0.8 * gain * beat, into: track)
            // A thump in the low mids, so it carries on a phone's speaker.
            track.add(
                at: at + offset, length: 0.18, gain: 0.35 * gain * beat,
                glide(from: 190, to: 90, over: 0.12) >>> { $0 * exp(-$1 * 22) })
        }
    }
}

/// The strings climb a semitone at a time as he rises behind her, louder and higher until they almost scream.
func catmanClimb(into track: Track) {
    let c = CatmanCue.self
    let o = Orchestra.self
    let steps = 12
    let span = (c.pawUp - c.behind) / Double(steps)
    for i in 0..<steps {
        let at = c.behind + Double(i) * span
        let u = Double(i) / Double(steps - 1)
        o.violinTrem.play(
            65 + i, at: at, length: span + 0.05, gain: 0.9 + 1.1 * u, release: 0.15, attack: 0.1, into: track)
        if i >= steps / 2 {
            o.violinTrem.play(
                77 + i, at: at, length: span + 0.05, gain: 0.4 + 0.9 * u, release: 0.15, attack: 0.1, into: track)
        }
    }
    o.celloTrem.play(53, at: c.behind, length: c.pawUp - c.behind, gain: 0.8, attack: 1.5, into: track)
    o.violinsLoud.play(
        89, at: c.cutTimes[5], length: c.pawUp - c.cutTimes[5], gain: 1.2, attack: 0.4, from: 0.1, into: track)
}

/// The theme's last note at last: F, the whole orchestra at once.
func catmanHit(at: Double, length: Double, release: Double, _ parts: Set<Part>, into track: Track) {
    let o = Orchestra.self
    func play(_ instrument: Instrument, _ notes: [Int], gain: Double) {
        for note in notes {
            instrument.play(note, at: at, length: length, gain: gain, release: release, from: 0.05, into: track)
        }
    }
    if parts.contains(.bass) {
        play(o.cellosLoud, [41, 53], gain: 0.8)
        play(o.trombones, [41, 53], gain: 0.6)
    }
    if parts.contains(.chords) {
        play(o.horn, [65, 69, 72], gain: 0.7)
        play(o.violinsLoud, [77, 81], gain: 0.8)
    }
    if parts.contains(.melody) {
        play(o.violinsLoud, [89], gain: 0.9)
        play(o.flute, [89], gain: 0.6)
    }
    if parts.contains(.drums) {
        o.timpaniLoud.play(0, at: at, length: length + release, gain: 1.2, into: track)
        o.bassDrumLoud.play(0, at: at, length: length + release, gain: 1.0, into: track)
    }
    if parts.contains(.transitions) {
        o.crash.play(0, at: at, length: length + release, gain: 0.5, release: release, into: track)
    }
}

/// The fight: the theme at full tilt, the whole orchestra, until ginger runs and it stops dead.
func catmanFight(_ parts: Set<Part>, into track: Track) {
    let o = Orchestra.self
    let half = Score.beat / 2
    for bar in 0..<4 {
        let at = CatmanCue.fight + Double(bar) * 2
        let chord = Score.chords[bar]
        let root = Score.roots[bar]
        if parts.contains(.bass) {
            for i in 0..<8 {
                o.celloSpic.play(root - 12, at: at + Double(i) * half, length: 0.2, gain: 0.3, into: track)
            }
        }
        if parts.contains(.chords) {
            for note in chord {
                o.trombones.play(note - 12, at: at, length: 2, gain: 0.45, release: 0.2, attack: 0.03, into: track)
                o.violins.play(
                    note + 12, at: at, length: 2, gain: 0.5, release: 0.2, attack: 0.05, from: 0.15, into: track)
            }
        }
        if parts.contains(.melody) {
            for note in catmanTune(Score.melody[bar], at: at, step: half) {
                o.violinsLoud.play(
                    note.note + 12, at: note.at, length: note.length, gain: 1.4, release: 0.12, attack: 0.02,
                    from: 0.1, into: track)
                o.horn.play(
                    note.note, at: note.at, length: note.length, gain: 1.0, release: 0.12, attack: 0.02, into: track)
            }
        }
        if parts.contains(.drums) {
            for beat in 0..<4 {
                o.timpani.play(0, at: at + Double(beat) * Score.beat, length: 0.6, gain: 0.6, into: track)
            }
            o.bassDrumLoud.play(0, at: at, length: 0.8, gain: 0.7, into: track)
        }
    }
    if parts.contains(.transitions) {
        o.crash.play(0, at: CatmanCue.fight, length: 2, gain: 0.45, into: track)
    }
}

/// After the thunder, the theme as it should be, in tune, on a low cello, with violas under it. It stops dead when
/// she stirs.
func catmanGuardTheme(_ parts: Set<Part>, into track: Track) {
    let o = Orchestra.self
    let start = CatmanCue.thunder + 0.3
    if parts.contains(.melody) {
        for note in catmanTune(Score.melody[0], at: start, step: 0.4) {
            o.cellos.play(
                note.note - 24, at: note.at, length: note.length, gain: 1.1, release: 0.3, attack: 0.06, from: 0.15,
                into: track)
        }
    }
    if parts.contains(.chords) {
        for note in [57, 60, 65] {
            CatmanSound.violas.play(
                note, at: start, length: CatmanCue.twitchAgain - start, gain: 0.5, attack: 0.8, from: 0.3,
                into: track)
        }
    }
}

/// Over the cat signal: the cello takes the theme up again and the orchestra swells in under it, dipping for his
/// yawn, to the final F.
func catmanSignalTheme(_ parts: Set<Part>, into track: Track) {
    let c = CatmanCue.self
    let o = Orchestra.self
    let section = Track(seconds: c.end)
    let step = 0.35
    let bars = [c.signal, c.signal + 2.8]
    var tune: [(at: Double, note: Int, length: Double)] = []
    for (bar, at) in bars.enumerated() { tune += catmanTune(Score.melody[bar], at: at, step: step) }
    // The theme's last bar, quick, into the F.
    let run = c.signal + 5.6
    tune += [72, 70, 69, 67].enumerated().map { (run + Double($0.offset) * step, $0.element, step) }
    if parts.contains(.melody) {
        for note in tune {
            o.cellos.play(
                note.note - 24, at: note.at, length: note.length, gain: 2, release: 0.25, attack: 0.05, from: 0.15,
                into: section)
            if note.at >= bars[1] {
                o.violinsLoud.play(
                    note.note + 12, at: note.at, length: note.length, gain: 1.2, release: 0.2, attack: 0.04,
                    from: 0.15, into: section)
            }
        }
    }
    // F, C, then B flat and C into the F.
    let harmony: [(at: Double, until: Double, chord: Int)] = [
        (c.signal, bars[1], 0), (bars[1], run, 1), (run, run + 0.7, 3), (run + 0.7, c.title, 1),
    ]
    for (at, until, index) in harmony {
        let chord = Score.chords[index]
        if parts.contains(.chords) {
            for note in chord {
                CatmanSound.violas.play(
                    note - 12, at: at, length: until - at, gain: 0.5, release: 0.15, attack: 0.3, from: 0.3,
                    into: section)
                if at >= bars[1] {
                    o.trombones.play(
                        note - 12, at: at, length: until - at, gain: 0.25, release: 0.1, attack: 0.1, into: section)
                    o.violins.play(
                        note + 12, at: at, length: until - at, gain: 0.2, release: 0.1, attack: 0.2, from: 0.2,
                        into: section)
                }
            }
        }
        if parts.contains(.bass) && at >= bars[1] {
            o.cellosLoud.play(
                Score.roots[index] - 12, at: at, length: until - at, gain: 0.3, release: 0.1, attack: 0.1, from: 0.1,
                into: section)
        }
    }
    if parts.contains(.drums) {
        o.bassDrum.play(0, at: bars[1], length: 1, gain: 0.7, into: section)
        o.roll.play(0, at: run, length: c.title - run, gain: 2, swell: { u in 0.3 + 0.7 * u / 1.4 }, into: section)
    }
    if parts.contains(.transitions) {
        o.crash.playReversed(endingAt: c.title, length: 1.4, gain: 0.35, into: section)
    }
    // It swells from the cello alone to the whole orchestra, and dips while he yawns.
    let first = Int(c.signal * sampleRate)
    for i in first..<min(Int(c.title * sampleRate), section.samples.count) {
        let t = Double(i) / sampleRate
        let swell = lerp(0.6, 1, clamp01((t - c.signal) / 5))
        let yawn = t - c.yawn
        let dip = yawn < 0 || yawn > 1.1 ? 1 : 1 - 0.7 * min(1, yawn / 0.15, (1.1 - yawn) / 0.3)
        track.samples[i] += section.samples[i] * Float(swell * dip)
    }
}

// MARK: - Sound effects

extension Effects {
    /// Rain on the Dock: filtered noise, steady.
    func catmanRain(from: Double, until: Double, gain: Double = 0.06) {
        var noise = Noise(state: seed)
        var low = LowPass()
        var high = LowPass()
        let length = until - from
        track.add(at: from, length: length, gain: gain) { u in
            let n = noise.next()
            return (low(n, cutoff: 4000) - high(n, cutoff: 600)) * min(1, u * 200, (length - u) * 200)
        }
    }

    /// Thunder: a crack, then a long rumble with some low mids in it, so a phone can play it.
    func catmanThunder(_ at: Double, gain: Double, length: Double = 3.5) {
        var noise = Noise(state: seed &+ UInt64(at * 1000))
        var deep = LowPass()
        var body = LowPass()
        var crack = LowPass()
        track.add(at: at, length: length, gain: gain) { u in
            let n = noise.next()
            let roll = 0.6 + 0.4 * sin(u * 9) * sin(u * 3.7)
            let rumble = (deep(n, cutoff: 110) * 2.2 + body(n, cutoff: 450) * 0.5) * roll * exp(-u * 1.1)
            let snap = crack(n, cutoff: 3000) * exp(-u * 9) * 0.5
            return (rumble + snap) * min(1, u * 40)
        }
    }

    /// Breathing, slow and close: filtered noise swelling in and out.
    func catmanBreathing(from: Double, until: Double, every: Double = 2.4, gain: Double = 0.05) {
        var at = from
        while at < until {
            catmanBreath(at, length: min(1.9, until - at), gain: gain)
            at += every
        }
    }

    /// One breath: in, then out, through a band of noise.
    func catmanBreath(_ at: Double, length: Double = 1.9, gain: Double = 0.05, brightness: Double = 1) {
        var noise = Noise(state: seed)
        var low = LowPass()
        var high = LowPass()
        track.add(at: at, length: length, gain: gain) { u in
            let n = noise.next()
            let band = low(n, cutoff: 1600 * brightness) - high(n, cutoff: 350)
            let phase = u / length
            let shape = phase < 0.4 ? sin(.pi * phase / 0.4) * 0.6 : sin(.pi * (phase - 0.4) / 0.6)
            return band * shape
        }
    }

    /// A tiny snore: a soft, nasal rumble, then a little whistle out.
    func catmanSnore(_ at: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: 0.7, gain: 0.5) { u in
            let rattle = pow(0.5 + 0.5 * sin(2 * .pi * 32 * u), 2)
            return filter(noise.next(), cutoff: 700) * rattle * sin(.pi * u / 0.7)
        }
        track.add(
            at: at + 0.75, length: 0.35, gain: 0.03,
            glide(from: 1100, to: 850, over: 0.35) >>> { s, u in s * sin(.pi * u / 0.35) })
    }

    /// A metal scrape for a claw: the gong scraped, short.
    func catmanScrape(_ at: Double, length: Double, gain: Double) {
        let sample = CatmanSound.scrape.notes[0]
        track.add(at: at, length: length, gain: gain) { u in
            sample.at((u + 0.5) * sample.rate) * min(1, u * 60, (length - u) * 30)
        }
    }

    /// A growl: rough, low noise, pulsing.
    func catmanGrowl(_ at: Double, length: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: length, gain: 1.4) { u in
            let rough = 0.5 + 0.5 * sin(2 * .pi * 27 * u) * sin(2 * .pi * 3 * u)
            return filter(noise.next(), cutoff: 500) * rough * min(1, u * 20, (length - u) * 20)
        }
    }

    /// A soft sigh: breath falling away.
    func catmanSigh(_ at: Double) {
        catmanBreath(at, length: 1.2, gain: 0.07, brightness: 0.8)
    }

    /// An 8-bit note: a square wave with a quick decay.
    func catmanChip(_ at: Double, _ note: Int, length: Double, gain: Double, duty: Double = 0.25) {
        let f = midi(note)
        track.add(at: at, length: length, gain: gain) { u in
            square(u * f, duty: duty) * min(1, (length - u) / 0.03) * (0.7 + 0.3 * exp(-u * 8))
        }
    }

    /// The cheap 8-bit ta-da.
    func catmanTaDa(_ at: Double) {
        catmanChip(at, 72, length: 0.1, gain: 0.07)
        for note in [77, 81, 84] { catmanChip(at + 0.14, note, length: 0.55, gain: 0.05) }
    }

    /// An 8-bit slap: a burst of crunchy noise and a falling square.
    func catmanSlap(_ at: Double, pitch: Double) {
        var noise = Noise(state: seed)
        var held = 0.0
        track.add(at: at, length: 0.09, gain: 0.12) { u in
            if Int(u * sampleRate) % 6 == 0 { held = noise.next() > 0 ? 1 : -1 }
            return held * exp(-u * 40)
        }
        var phase = 0.0
        track.add(at: at, length: 0.12, gain: 0.06) { u in
            phase += lerp(700 * pitch, 180 * pitch, u / 0.12) / sampleRate
            return square(phase) * exp(-u * 18)
        }
    }

    /// Ginger's feet scrabbling away, in 8 bits, fading off.
    func catmanScrabble(_ at: Double) {
        for i in 0..<14 {
            let when = at + Double(i) * 0.055
            catmanChip(when, 40 + (i % 3) * 5, length: 0.04, gain: 0.08 * (1 - Double(i) / 16), duty: 0.5)
        }
    }

    /// Something falling over, far off: a muffled clatter.
    func catmanCrash(_ at: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: 0.8, gain: 0.25) { u in filter(noise.next(), cutoff: 900) * exp(-u * 6) }
        for (i, note) in [64, 59, 67].enumerated() {
            catmanChip(at + Double(i) * 0.07, note, length: 0.12, gain: 0.025, duty: 0.125)
        }
    }

    /// A little yawn: a squeak rising, then falling away.
    func catmanYawn(_ at: Double) {
        var phase = 0.0
        track.add(at: at, length: 0.9, gain: 0.05) { u in
            phase += (520 + 380 * sin(.pi * min(1, u / 0.9))) / sampleRate
            return sin(2 * .pi * phase) * sin(.pi * u / 0.9)
        }
    }

    func catman() {
        let c = CatmanCue.self
        // Rain all through, except the silence under the claws and the freeze.
        catmanRain(from: 0, until: c.pawUp)
        catmanRain(from: c.fight, until: c.end)
        // Ginger breathing, close, while he stalks her. Not once he has gone.
        catmanBreathing(from: 0, until: c.twitch)
        catmanBreathing(from: c.slideBack, until: c.gone)
        catmanSnore(c.snore)
        // A click as each running dot dies.
        for out in CatmanPOV.apps.compactMap(CatmanPOV.dotOut) where out > c.pov {
            click(out)
        }
        // Thunder: near, nearer, distant through the fight, and huge a second after the reveal.
        catmanThunder(c.lightning + 0.3, gain: 1.0)
        catmanThunder(c.lightningAgain + 0.4, gain: 0.8)
        for strike in c.strikes where strike.at > c.fight && strike.at < c.legsIt {
            catmanThunder(strike.at + 0.2, gain: 0.3 * strike.strength, length: 1.2)
        }
        catmanThunder(c.thunder, gain: 1.6, length: 4)
        tick(c.twitch, gain: 0.1)
        catmanSigh(c.sigh)
        // The claws sliding out, one at a time, then the claws again.
        for i in 0..<4 { catmanScrape(c.cutTimes[1] + Double(i) * 0.14, length: 0.13, gain: 0.5) }
        catmanGrowl(c.cutTimes[4], length: 0.4)
        catmanScrape(c.cutTimes[7], length: 0.2, gain: 0.7)
        // One soft breath from her, in the silence.
        catmanBreath(c.breath, length: 1.4, gain: 0.06, brightness: 1.3)
        // Catman, flat out, into ginger.
        whoosh(c.tackle - 0.1, length: 0.25, gain: 0.6)
        catmanTaDa(c.plotTwist)
        for i in 0..<22 {
            let at = c.fight + 0.1 + Double(i) * 0.31 + 0.12 * catmanRandom(i + 100)
            catmanSlap(at, pitch: 0.8 + 0.6 * catmanRandom(i + 200))
        }
        catmanScrabble(c.scrabble)
        whoosh(c.bolt, length: 0.35, gain: 0.4)
        catmanCrash(c.crash)
        // She stirs, settles, and he slips away.
        catmanSnore(c.twitchAgain + 0.6)
        whoosh(c.lookUp + 0.4, length: 0.6, gain: 0.3)
        catmanYawn(c.yawn)
        catmanSnore(c.end - 1.6)
    }
}

#endif
