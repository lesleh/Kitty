// The blowup video, made 2026-12-07: the cat pats a heart bar stuck at 5 likes in 200 views while the captions
// promise to keep posting until he blows up. On the drop the bar fills and he does, into his own pixels, then
// he puts himself back together and starts again.
//
// The cues and the heart bar's fill are for the picture and the sound. The rest is built into one of them: the
// picture with -D PICTURE and the sound with -D SOUND. 2026-12-07-blowup.sh builds them. The pixel helper comes
// from 2026-12-04-glowup.swift and the thud from 2026-12-04-mouse.swift.

import Foundation

#if PICTURE
import CoreGraphics
#endif

/// When things happen in the blowup video.
enum BlowupCue {
    /// The paw hits the heart bar on the first frame, then on every half-beat.
    static let pats = [0.0, 0.5, 1.0, 1.5]
    static let sitBack = 2.0
    /// A loading blip on every beat, as if the bar were filling.
    static let blips = Array(stride(from: 4.0, to: 12.0, by: 0.5))
    /// He looks at the camera, then washes a paw.
    static let deadpan = 6.0
    static let groom = 8.0
    static let blink = 11.0
    /// The bar starts to climb.
    static let climb = 12.0
    /// The bar races to full and he swells.
    static let swell = Music.breakdown
    static let boom = Music.drop
    /// The bar drains back down.
    static let drain = 15.0
    /// His pixels go back, a row at a time from the bottom.
    static let rebuild = 17.0
    static let rebuildRow = 0.055
    static let rows = 6...31
    /// He is whole again.
    static let whole = 19.0

    /// When a row of the cat's pixels starts back to its place.
    static func rowStart(_ row: Int) -> Double {
        rebuild + Double(rows.upperBound - min(max(row, rows.lowerBound), rows.upperBound)) * rebuildRow
    }
}

/// The heart bar's height in pixels, and how many are filled at a time: one, the 5 likes in 200 views, until the
/// climb before the drop.
let blowupBarHeight = 30

func blowupFill(_ t: Double) -> Int {
    let full = Double(blowupBarHeight)
    let fill: Double =
        switch t {
        case ..<BlowupCue.climb: 1
        case ..<BlowupCue.swell: lerp(1, 8, (t - BlowupCue.climb) / (BlowupCue.swell - BlowupCue.climb))
        case ..<BlowupCue.boom: lerp(8, full, pow((t - BlowupCue.swell) / (BlowupCue.boom - BlowupCue.swell), 2))
        case ..<BlowupCue.drain: full
        case ..<BlowupCue.rebuild:
            lerp(full, 1, 1 - pow(1 - (t - BlowupCue.drain) / (BlowupCue.rebuild - BlowupCue.drain), 2))
        default: 1
        }
    return Int(fill.rounded(.down))
}

// MARK: - Picture

#if PICTURE

/// The camera, a little left of the opening camera so the heart bar is in the shot.
let blowupCamera = Camera(x: home + 45, zoom: 2.3, feet: 1350, below: 30)
/// The heart bar, in screen points: it stands on the Dock with its right edge just inside the paw's reach.
let blowupBarRight = home + spritePixel
let blowupBarWidth = 6.0
let heartPink = CGColor(srgbRed: 0.95, green: 0.36, blue: 0.5, alpha: 1)

/// The cat's sitting pixels with wide eyes, as he looks just before he goes, by sprite-pixel position.
let blowupPixels: [(x: Int, y: Int, colour: CGColor)] = {
    var pixels: [String: (x: Int, y: Int, colour: CGColor)] = [:]
    for pixel in opaquePixels("cat-ginger-sit-0") { pixels["\(pixel.x),\(pixel.y)"] = pixel }
    for eyeX in [9, 18] {
        for pixel in opaquePixels(Coat.ginger.face("eyes-hunting")) {
            pixels["\(eyeX + pixel.x),\(10 + pixel.y)"] = (eyeX + pixel.x, 10 + pixel.y, pixel.colour)
        }
    }
    return Array(pixels.values).sorted { ($0.y, $0.x) < ($1.y, $1.x) }
}()

/// How big he has swollen: a pixel at a time through the hush, half as big again by the drop.
func blowupSwell(_ t: Double) -> Double {
    1 + (8 * clamp01((t - BlowupCue.swell) / (BlowupCue.boom - BlowupCue.swell))).rounded(.down) / 16
}

/// Where a pixel of the cat sits at a given swell, in screen points, from the bottom middle of his frame.
func blowupSpot(_ pixel: (x: Int, y: Int, colour: CGColor), swell: Double) -> CGPoint {
    let p = spritePixel * swell
    return CGPoint(x: home + 16 * spritePixel + (Double(pixel.x) - 16) * p, y: ground - (32 - Double(pixel.y)) * p)
}

/// Where a pixel lands after the burst, and how long it takes, from its own fling out and down again.
func blowupLanding(_ i: Int) -> (start: CGPoint, velocity: CGPoint, landsAfter: Double, at: CGPoint) {
    let pixel = blowupPixels[i]
    let start = blowupSpot(pixel, swell: 1.5)
    let centre = CGPoint(x: home + 16 * spritePixel, y: ground - 21 * spritePixel)
    let (dx, dy) = (start.x - centre.x, start.y - centre.y)
    let length = max(1, hypot(dx, dy))
    let speed = 140 + 200 * hash(i + 3100)
    let velocity = CGPoint(
        x: dx / length * speed + (hash(i + 3200) - 0.5) * 80, y: dy / length * speed - 160 - 120 * hash(i + 3300))
    // A few pixels land on others, so the heap is lumpy.
    let landY = ground - spritePixel * (hash(i + 3400) < 0.3 ? 2 : 1)
    let gravity = 1300.0
    let landsAfter = (-velocity.y + sqrt(velocity.y * velocity.y + 2 * gravity * (landY - start.y))) / gravity
    let landX = min(max(start.x + velocity.x * landsAfter, 132), 318)
    return (start, velocity, landsAfter, CGPoint(x: (landX / spritePixel).rounded() * spritePixel, y: landY))
}

let blowupLandings = blowupPixels.indices.map(blowupLanding)

/// The heart bar standing on the Dock, with the heart on top, `fill` pixels full. `wobble` moves it sideways in
/// sprite pixels, and a full bar flashes.
func drawHeartBar(fill: Int, wobble: Double, flashing: Bool, t: Double, ctx: CGContext) {
    let p = spritePixel
    let left = blowupBarRight - blowupBarWidth * p + (wobble.rounded() * p)
    let top = ground - Double(blowupBarHeight + 2) * p
    let outer = CGRect(x: left, y: top, width: blowupBarWidth * p, height: Double(blowupBarHeight + 2) * p)
    ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
    ctx.fill(CGRect(x: outer.minX - p, y: ground - p, width: outer.width + 2 * p, height: p))
    ctx.setFillColor(pixelPlum)
    ctx.fill(outer)
    let inside = outer.insetBy(dx: p, dy: p)
    ctx.setFillColor(pixelCream)
    ctx.fill(inside)
    let lit = flashing && Int(t / 0.1) % 2 == 0
    ctx.setFillColor(lit ? CGColor(gray: 1, alpha: 1) : heartPink)
    let filled = Double(fill) * p
    ctx.fill(CGRect(x: inside.minX, y: inside.maxY - filled, width: inside.width, height: filled))
    drawSprite("cat-effect-heart-0", x: outer.midX - 3.5 * p, y: top - 7 * p, ctx: ctx)
}

/// The bar's knock from each pat: a sideways wobble that dies away.
func barWobble(_ t: Double) -> Double {
    BlowupCue.pats.reduce(0) { sum, at in
        let since = t - at
        return sum + (since >= 0 && since < 0.35 ? -1.4 * exp(-since * 8) * cos(since * 40) : 0)
    }
}

/// The heart bar, drawn behind the cat.
func withBar(_ shot: inout Shot, _ t: Double) {
    let fill = blowupFill(t)
    let wobble = barWobble(t)
    let flashing = t >= BlowupCue.boom && t < BlowupCue.drain
    shot.behind = { ctx in drawHeartBar(fill: fill, wobble: wobble, flashing: flashing, t: t, ctx: ctx) }
}

/// A swat at the bar whose paw hits at `at`, or nil when no swat is playing. The nudge puts the strike itself, not
/// the wind-up, on the frame of the hit.
func barSwat(_ t: Double, at: Double) -> Pose? {
    clipFrame(swatClip.0, swatClip.1, t - at + swatHitsAfter + 0.001).map { Pose(animation: "swat-left", frame: $0) }
}

/// The camera's slow push in, so the long still stretch never looks like a still.
func blowupZoom(_ t: Double) -> Double {
    ramp(t, 0, BlowupCue.climb, 2.3, 2.45, { $0 })
}

/// 0 to 4 s. The paw hits the bar on the first frame and pats it on every half-beat. Nothing moves. He sits back.
func patting(_ t: Double) -> Shot {
    var shot = Shot()
    withBar(&shot, t)
    shot.pose.eyes = t < BlowupCue.sitBack + 1 ? .gaze(-1, 0) : .named("fed-up")
    for at in BlowupCue.pats {
        if let swat = barSwat(t, at: at) { shot.pose = swat }
    }
    shot.camera = blowupCamera
    shot.camera.zoom = blowupZoom(t) + punch(t, BlowupCue.pats[0], 0.12)
    shot.shake = shake(t, BlowupCue.pats[0], 22)
    for at in BlowupCue.pats.dropFirst() {
        shot.camera.zoom += punch(t, at, 0.04)
        shot.shake += shake(t, at, 6)
    }
    return shot
}

/// 4 to 12 s. The loading blips play and nothing fills. He looks at the bar, at the camera, washes a paw, blinks.
func waiting(_ t: Double) -> Shot {
    var shot = Shot()
    withBar(&shot, t)
    shot.camera = blowupCamera
    shot.camera.zoom = blowupZoom(t)
    shot.pose.eyes = t < BlowupCue.deadpan ? .gaze(-1, 0) : .named("fed-up")
    if let frame = clipFrame([0, 1, 0, 1, 0, 1, 2, 3, 2, 3, 2], every: 0.18, t - BlowupCue.groom) {
        shot.pose = Pose(animation: "groom", frame: frame)
    } else if t >= BlowupCue.groom {
        shot.pose.eyes = t >= BlowupCue.blink && t < BlowupCue.blink + 0.15 ? .named("closed") : .gaze(0, 0)
    }
    return shot
}

/// 12 to 13 s. The bar starts to climb. He sits up and stares at it.
func climbing(_ t: Double) -> Shot {
    var shot = Shot()
    withBar(&shot, t)
    shot.camera = blowupCamera
    shot.camera.zoom = blowupZoom(t) + ramp(t, BlowupCue.climb, BlowupCue.swell, 0, 0.1)
    shot.pose = Pose(eyes: .named("hunting"), lift: hop(t - BlowupCue.climb, height: 3))
    return shot
}

/// 13 to 14 s. The hush: the bar races to full and he swells a pixel at a time, shaking.
func swelling(_ t: Double) -> Shot {
    var shot = Shot()
    withBar(&shot, t)
    shot.catHidden = true
    shot.camera = blowupCamera
    shot.camera.zoom = blowupZoom(t) + 0.1 + ramp(t, BlowupCue.swell, BlowupCue.boom, 0, 0.2, easeIn)
    shot.shake = ramp(t, BlowupCue.swell, BlowupCue.boom, 0, 6, easeIn)
    shot.night = 0.3 * clamp01((t - BlowupCue.swell) / 0.2)
    let swell = blowupSwell(t)
    let u = clamp01((t - BlowupCue.swell) / (BlowupCue.boom - BlowupCue.swell))
    // The shake goes from a shiver to a rattle, in whole sprite pixels.
    let jitter = (sin(t * 90) * (0.4 + 1.4 * u)).rounded() * spritePixel
    shot.inFront = { ctx in
        let p = spritePixel * swell
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
        let shadowLeft = home + 16 * spritePixel - 12 * p + jitter
        ctx.fill(CGRect(x: shadowLeft, y: ground - spritePixel, width: 24 * p, height: spritePixel))
        for pixel in blowupPixels {
            let spot = blowupSpot(pixel, swell: swell)
            ctx.setFillColor(pixel.colour)
            // A hair oversized, so no seams show between pixels at an in-between size.
            ctx.fill(CGRect(x: spot.x + jitter, y: spot.y, width: p + 0.3, height: p + 0.3))
        }
    }
    return shot
}

/// Where each of his pixels is, and how big, from the burst to when he is whole again.
func drawScattered(_ t: Double, ctx: CGContext) {
    for (i, pixel) in blowupPixels.enumerated() {
        let landing = blowupLandings[i]
        let flying = min(t - BlowupCue.boom, landing.landsAfter)
        var spot =
            flying < landing.landsAfter
            ? CGPoint(
                x: landing.start.x + landing.velocity.x * flying,
                y: landing.start.y + landing.velocity.y * flying + 650 * flying * flying)
            : landing.at
        spot.x = min(max(spot.x, 132), 318)
        var size = spritePixel * lerp(1.5, 1, clamp01((t - BlowupCue.boom) / 0.2))
        let start = BlowupCue.rowStart(pixel.y)
        if t >= start {
            let u = easeInOut(clamp01((t - start) / 0.35))
            let target = blowupSpot(pixel, swell: 1)
            spot = CGPoint(x: lerp(landing.at.x, target.x, u), y: lerp(landing.at.y, target.y, u) - 30 * sin(.pi * u))
            size = spritePixel
        }
        ctx.setFillColor(pixel.colour)
        ctx.fill(CGRect(x: spot.x, y: spot.y, width: size + 0.3, height: size + 0.3))
    }
}

/// 14 to 19 s. He bursts into his pixels on the drop, they rain onto the Dock, the bar drains, and then his pixels
/// creep back into place a row at a time.
func scattered(_ t: Double) -> Shot {
    var shot = Shot()
    withBar(&shot, t)
    shot.catHidden = true
    let since = t - BlowupCue.boom
    shot.camera = blowupCamera
    shot.camera.zoom = ramp(t, BlowupCue.boom, BlowupCue.whole, 2.4, 2.3) + punch(t, BlowupCue.boom, 0.2)
    shot.shake = shake(t, BlowupCue.boom, 26)
    shot.flash = 0.7 * exp(-since * 8)
    shot.night = 0.3 * (1 - clamp01(since / 0.15))
    shot.inFront = { ctx in drawScattered(t, ctx: ctx) }
    return shot
}

/// 19 to 20 s. Whole again, he turns back to the bar and winds up the swat that lands on the first frame.
func again(_ t: Double) -> Shot {
    var shot = Shot()
    withBar(&shot, t)
    shot.camera = blowupCamera
    shot.pose.eyes = t < BlowupCue.whole + 0.25 ? .named("hunting") : .gaze(-1, 0)
    if let swat = barSwat(t, at: duration) { shot.pose = swat }
    return shot
}

func blowupScene(_ t: Double) -> Shot {
    switch t {
    case ..<BlowupCue.blips[0]: patting(t)
    case ..<BlowupCue.climb: waiting(t)
    case ..<BlowupCue.swell: climbing(t)
    case ..<BlowupCue.boom: swelling(t)
    case ..<BlowupCue.whole: scattered(t)
    default: again(t)
    }
}

// Few words, each held 2 seconds or more. The hush before the drop has no caption.
let blowupCaptions: [(Double, String)] = [
    (0.0, "day 8 of\n*200 view jail*"),
    (BlowupCue.blips[0], "posting until my\ncat *blows up*"),
    (BlowupCue.climb, ""),
    (BlowupCue.boom, "*not like that*"),
    (BlowupCue.rebuild, "*3 more* tomorrow"),
]

let blowupPixelCaptions = PixelCaptions(
    blowupCaptions,
    hits: [(BlowupCue.pats[0], true), (BlowupCue.boom, true)] + BlowupCue.pats.dropFirst().map { ($0, false) },
    impacts: [BlowupCue.boom])

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// A dull knock on the heart bar.
    func bonk(_ at: Double) {
        track.add(at: at, length: 0.12, gain: 0.35, glide(from: 240, to: 150, over: 0.1) >>> { $0 * exp(-$1 * 30) })
    }

    /// The blowup video's sound effects.
    func blowup() {
        thud(BlowupCue.pats[0])
        for at in BlowupCue.pats {
            swipe(at, gain: at == 0 ? 1 : 0.7)
            bonk(at)
        }
        // The loading blips, high and low like a progress beep, for a bar that does not move.
        for (i, at) in BlowupCue.blips.enumerated() { blip(at, i % 2 == 0 ? 84 : 79, gain: 0.07) }
        // A tick for each pixel the bar climbs, rising in pitch.
        var last = blowupFill(BlowupCue.climb)
        var at = BlowupCue.climb
        while at < BlowupCue.boom {
            let fill = blowupFill(at)
            if fill > last { blip(at, 60 + fill, gain: 0.06 + 0.1 * Double(fill) / Double(blowupBarHeight)) }
            last = fill
            at += 1 / 120
        }
        pop(BlowupCue.climb, 0.8)
        // The swell: a whine rising through the hush, wobbling faster as it goes.
        var phase = 0.0
        let swell = BlowupCue.boom - BlowupCue.swell
        track.add(at: BlowupCue.swell, length: swell, gain: 0.1) { u in
            let k = u / swell
            phase += (220 + 900 * k * k) * (1 + 0.04 * sin(2 * .pi * (6 + 20 * k) * u)) / sampleRate
            return square(phase, duty: 0.25) * min(1, u * 20) * k
        }
        // The boom: a thud under a long crunch of noise, then the pixels pattering down.
        thud(BlowupCue.boom, gain: 1.2)
        var crunch = Noise(state: seed)
        var crunchFilter = LowPass()
        track.add(at: BlowupCue.boom, length: 0.7, gain: 0.8) { u in
            crunchFilter(crunch.next(), cutoff: 5000 * exp(-u * 6) + 200) * exp(-u * 6)
        }
        for i in 0..<16 { tick(BlowupCue.boom + 0.3 + 0.04 * Double(i) + 0.02 * sin(Double(i) * 7), gain: 0.07) }
        // A click for each row of pixels going back.
        for row in BlowupCue.rows { click(BlowupCue.rowStart(row) + 0.35) }
        sparkle(BlowupCue.whole)
    }
}

#endif
