// The blowup video, made 2026-12-07: the cat pats a heart bar stuck at 5 likes in 200 views while the captions
// promise to keep posting until he blows up. He pumps the views up by hand, one at a time, until they take off. On
// the drop the bar fills and he blows up, into his own pixels, then he puts himself back together and starts again.
//
// The cues and the heart bar's fill are for the picture and the sound. The rest is built into one of them: the
// picture with -D PICTURE and the sound with -D SOUND. 2026-12-07-blowup.sh builds them. The pixel helpers come
// from 2026-12-04-glowup.swift and the thud from 2026-12-04-mouse.swift.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
import CoreText
#endif

/// The cat pats a heart bar stuck at 5 likes in 200 views until the drop fills it, and he blows up into his
/// own pixels, then puts himself back together.
struct BlowupVideo: Video {
    let name = "blowup"
    #if PICTURE
    func scene(_ t: Double) -> Shot { blowupScene(t) }
    var captions: [(Double, String)] { blowupCaptions }
    var pixelCaptions: PixelCaptions? { blowupPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.blowup() }
    #endif
}

/// When things happen in the blowup video.
enum BlowupCue {
    /// The paw hits the heart bar on the first frame, then on every half-beat.
    static let pats = [0.0, 0.5, 1.0, 1.5]
    static let sitBack = 2.0
    /// A loading blip on every beat, as if the bar were filling, until the pump arrives.
    static let blips = Array(stride(from: 4.0, to: 6.0, by: 0.5))
    /// A bike pump drops in front of him.
    static let pumpDrop = 5.5
    static let pumpLands = 5.75
    /// He pumps the views up, a push on every beat, then frantically on every half-beat.
    static let frantic = 11.0
    static let pumps = Array(stride(from: 6.0, to: frantic, by: 0.5)) + [11.0, 11.25, 11.5, 11.75]
    /// The views take off, he shoves the pump aside, and Messages gets its first notification.
    static let climb = 12.0
    /// A double take: he looks at the camera, then snaps back to the counter.
    static let doubleTake = 12.5
    static let snapBack = 12.75
    /// The hush: he gets out a phone and refreshes it, a tap every quarter-beat.
    static let phoneOut = Music.breakdown
    static let taps = [13.0, 13.125, 13.25, 13.375]
    /// He drops the phone and blows up like a balloon, then floats off the Dock.
    static let inflate = 13.5
    static let float = 13.75
    static let boom = Music.drop
    /// The Messages icon bounces for each batch of notifications, as macOS does.
    static let bounces = [12.5, 13.0, 13.25, 13.5, 13.75]
    /// The view counter and the Messages badge, and when each changes: a view per push, then the climb.
    static let pumpViews: [(at: Double, text: String)] =
        [(pumpLands, "200")] + pumps.enumerated().map { ($1, "\(201 + $0)") }
    static let climbViews: [(at: Double, text: String)] = [
        (12.0, "340"), (12.5, "700"), (13.0, "1.1k"), (13.125, "3.8k"), (13.25, "12k"), (13.375, "41k"),
        (13.5, "160k"), (13.75, "610k"), (13.9, "1.2M"),
    ]
    static let views = pumpViews + climbViews
    static let badges: [(at: Double, text: String)] = [
        (12.0, "1"), (12.5, "3"), (13.0, "8"), (13.125, "17"), (13.25, "36"), (13.375, "64"), (13.5, "99+"),
    ]
    /// The bar drains back down.
    static let drain = 15.0
    /// His pixels go back, a row at a time from the bottom.
    static let rebuild = 17.0
    static let rebuildRow = 0.055
    static let rows = 6...31
    /// He is whole again.
    static let whole = 19.0

    /// Whether the pump handle is down, from a push until the handle comes back up halfway to the next.
    static func pushed(_ t: Double) -> Bool {
        pumps.contains { at in t >= at && t < at + (at >= frantic ? 0.125 : 0.25) }
    }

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
        case ..<BlowupCue.phoneOut: lerp(1, 8, (t - BlowupCue.climb) / (BlowupCue.phoneOut - BlowupCue.climb))
        case ..<BlowupCue.boom:
            lerp(8, full, pow((t - BlowupCue.phoneOut) / (BlowupCue.boom - BlowupCue.phoneOut), 2))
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

/// The cat's sitting pixels with heart eyes and his tongue out, as he looks just before he goes, by sprite-pixel
/// position. The heart eyes come from stages/blowup.py.
let blowupPixels: [(x: Int, y: Int, colour: CGColor)] = {
    var pixels: [String: (x: Int, y: Int, colour: CGColor)] = [:]
    func add(_ name: String, at x: Int, _ y: Int) {
        for pixel in opaquePixels(name) {
            pixels["\(x + pixel.x),\(y + pixel.y)"] = (x + pixel.x, y + pixel.y, pixel.colour)
        }
    }
    add("cat-ginger-sit-0", at: 0, 0)
    for eyeX in [9, 18] { add(Coat.ginger.face("eyes-hearts"), at: eyeX, 10) }
    add(Coat.ginger.face("mouth-tongue"), at: 13, 15)
    return Array(pixels.values).sorted { ($0.y, $0.x) < ($1.y, $1.x) }
}()

/// How far he has blown up, wider than tall like a balloon, a step at a time from when he drops the phone.
func blowupScale(_ t: Double) -> (x: Double, y: Double) {
    let step = (8 * clamp01((t - BlowupCue.inflate) / (BlowupCue.boom - BlowupCue.inflate))).rounded(.down) / 8
    return (1 + 0.6 * step, 1 + 0.35 * step)
}

/// How far he has floated off the Dock, in points, bobbing as he rises.
func blowupLift(_ t: Double) -> Double {
    guard t >= BlowupCue.float else { return 0 }
    let u = clamp01((t - BlowupCue.float) / (BlowupCue.boom - BlowupCue.float))
    return (14 * easeOut(u) + 2 * sin((t - BlowupCue.float) * 30)).rounded()
}

/// Where a pixel of the cat sits, blown up and lifted, in screen points, from the bottom middle of his frame.
func blowupSpot(
    _ pixel: (x: Int, y: Int, colour: CGColor), scale: (x: Double, y: Double) = (1, 1), lift: Double = 0
) -> CGPoint {
    CGPoint(
        x: home + 16 * spritePixel + (Double(pixel.x) - 16) * spritePixel * scale.x,
        y: ground - lift - (32 - Double(pixel.y)) * spritePixel * scale.y)
}

/// Where a pixel lands after the burst, and how long it takes, from its own fling out and down again.
func blowupLanding(_ i: Int) -> (start: CGPoint, velocity: CGPoint, landsAfter: Double, at: CGPoint) {
    let pixel = blowupPixels[i]
    let start = blowupSpot(pixel, scale: blowupScale(BlowupCue.boom), lift: blowupLift(BlowupCue.boom))
    let centre = CGPoint(x: home + 16 * spritePixel, y: ground - blowupLift(BlowupCue.boom) - 26 * spritePixel)
    let (dx, dy) = (start.x - centre.x, start.y - centre.y)
    let length = max(1, hypot(dx, dy))
    let speed = 140 + 200 * hash(i + 3100)
    let up = dy / length * speed - 160 - 120 * hash(i + 3300)
    // A few pixels land on others, so the heap is lumpy.
    let landY = ground - spritePixel * (hash(i + 3400) < 0.3 ? 2 : 1)
    let gravity = 1300.0
    let landsAfter = (-up + sqrt(up * up + 2 * gravity * (landY - start.y))) / gravity
    // Pixels flung out of the shot land out of sight, and fly back in for the rebuild.
    let flung = start.x + (dx / length * speed + (hash(i + 3200) - 0.5) * 80) * landsAfter
    let landX = (flung / spritePixel).rounded() * spritePixel
    let velocity = CGPoint(x: (landX - start.x) / landsAfter, y: up)
    return (start, velocity, landsAfter, CGPoint(x: landX, y: landY))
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

/// The Messages icon in the Dock, under the heart bar, in screen points, and a plain piece of Dock to cover its
/// spot while it bounces.
let messagesFrame = CGRect(x: 141, y: 768, width: 56, height: 56)
let messagesIcon = desktop.cropping(
    to: CGRect(
        x: messagesFrame.minX * pixelsPerPoint, y: messagesFrame.minY * pixelsPerPoint,
        width: messagesFrame.width * pixelsPerPoint, height: messagesFrame.height * pixelsPerPoint))
let plainDock = desktop.cropping(
    to: CGRect(
        x: 200 * pixelsPerPoint, y: messagesFrame.minY * pixelsPerPoint, width: 4 * pixelsPerPoint,
        height: messagesFrame.height * pixelsPerPoint))
let badgeRed = CGColor(srgbRed: 1, green: 0.23, blue: 0.19, alpha: 1)

/// How high the Messages icon has bounced, in points: up and down in a quarter-second, as macOS bounces it.
func messagesBounce(_ t: Double) -> Double {
    BlowupCue.bounces.reduce(0) { most, at in
        let since = t - at
        return max(most, since >= 0 && since < 0.25 ? 16 * sin(.pi * since / 0.25) : 0)
    }
}

/// The Messages icon, lifted by its bounce, with a red badge counting notifications.
func drawMessages(bounce: Double, badge: (at: Double, text: String)?, t: Double, ctx: CGContext) {
    if bounce > 0, let messagesIcon, let plainDock {
        drawImage(plainDock, in: messagesFrame, ctx: ctx)
        drawImage(messagesIcon, in: messagesFrame.offsetBy(dx: 0, dy: -bounce), ctx: ctx)
    }
    guard let badge else { return }
    let font = NSFont.systemFont(ofSize: 10, weight: .bold)
    let line = CTLineCreateWithAttributedString(
        NSAttributedString(
            string: badge.text,
            attributes: [
                .font: font,
                NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 1, alpha: 1),
            ]))
    let textWidth = CTLineGetTypographicBounds(line, nil, nil, nil)
    let width = max(16, textWidth + 9)
    let age = t - badge.at
    let pop = age < 0.15 ? lerp(0.4, 1, easeOutBack(age / 0.15)) : 1
    ctx.saveGState()
    ctx.translateBy(x: messagesFrame.maxX - 6, y: messagesFrame.minY + 6 - bounce)
    ctx.scaleBy(x: pop, y: pop)
    ctx.setFillColor(badgeRed)
    ctx.addPath(
        CGPath(
            roundedRect: CGRect(x: -width / 2, y: -8, width: width, height: 16), cornerWidth: 8, cornerHeight: 8,
            transform: nil))
    ctx.fillPath()
    ctx.scaleBy(x: 1, y: -1)
    ctx.textPosition = CGPoint(x: -textWidth / 2, y: -3.5)
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

/// The view counter over his head, popping each time it changes, from the pump landing to the drop.
func withCounter(_ shot: inout Shot, _ t: Double, headTop: Double) {
    guard t < BlowupCue.boom, let views = BlowupCue.views.last(where: { $0.at <= t })
    else { return }
    let behind = shot.inFront
    let centre = CGPoint(x: home + 16 * spritePixel, y: min(628, headTop - 18))
    shot.inFront = { ctx in
        behind?(ctx)
        drawTag("\(views.text) views", centre: centre, px: 1.6, age: t - views.at, ctx: ctx)
    }
}

/// The bar's knock from each pat: a sideways wobble that dies away.
func barWobble(_ t: Double) -> Double {
    BlowupCue.pats.reduce(0) { sum, at in
        let since = t - at
        return sum + (since >= 0 && since < 0.35 ? -1.4 * exp(-since * 8) * cos(since * 40) : 0)
    }
}

/// The heart bar, drawn behind the cat. Each push of the pump puts a pixel of air in it, which leaks out again.
func withBar(_ shot: inout Shot, _ t: Double) {
    let fill = blowupFill(t) + (t < BlowupCue.climb && BlowupCue.pushed(t) ? 1 : 0)
    let wobble = barWobble(t)
    let flashing = t >= BlowupCue.boom && t < BlowupCue.drain
    let bounce = messagesBounce(t)
    let badge = t < BlowupCue.boom ? BlowupCue.badges.last(where: { $0.at <= t }) : nil
    shot.behind = { ctx in
        drawHeartBar(fill: fill, wobble: wobble, flashing: flashing, t: t, ctx: ctx)
        drawMessages(bounce: bounce, badge: badge, t: t, ctx: ctx)
    }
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

/// Where the pump stands, by its top left corner: dropping in front of him, shoved aside when the views take off,
/// then flung away by the boom.
func pumpSpot(_ t: Double) -> CGPoint {
    let standing = CGPoint(x: home + 10 * spritePixel, y: ground - 13 * spritePixel)
    if t < BlowupCue.pumpLands {
        let u = clamp01((t - BlowupCue.pumpDrop) / (BlowupCue.pumpLands - BlowupCue.pumpDrop))
        return CGPoint(x: standing.x, y: standing.y - 260 * (1 - u * u))
    }
    let shoved = ((14 * easeOut(clamp01((t - BlowupCue.climb) / 0.1))).rounded()) * spritePixel
    let aside = CGPoint(x: standing.x + shoved, y: standing.y)
    guard t >= BlowupCue.boom else { return aside }
    let since = t - BlowupCue.boom
    return CGPoint(x: aside.x + 300 * since, y: aside.y - 380 * since + 650 * since * since)
}

/// The pump's hose, along the Dock from the heart bar to the pump's foot at `foot`.
func drawHose(to foot: Double, ctx: CGContext) {
    ctx.setFillColor(pixelPlum)
    ctx.fill(CGRect(x: blowupBarRight, y: ground - 2 * spritePixel, width: foot - blowupBarRight, height: spritePixel))
}

/// The pump, and its hose until the boom snaps it.
func drawPump(_ t: Double, ctx: CGContext) {
    guard t >= BlowupCue.pumpDrop else { return }
    let spot = pumpSpot(t)
    if t >= BlowupCue.pumpLands && t < BlowupCue.boom { drawHose(to: spot.x + 2 * spritePixel, ctx: ctx) }
    drawSprite("blowup-pump", x: spot.x, y: spot.y, ctx: ctx)
}

/// 4 to 6 s. The loading blips play and nothing fills. He looks up as a pump drops in front of him.
func waiting(_ t: Double) -> Shot {
    var shot = Shot()
    withBar(&shot, t)
    shot.camera = blowupCamera
    shot.camera.zoom = blowupZoom(t)
    shot.shake = shake(t, BlowupCue.pumpLands, 8)
    shot.pose.eyes =
        switch t {
        case ..<(BlowupCue.pumpDrop - 0.25): .gaze(-1, 0)
        case ..<BlowupCue.pumpLands: .gaze(0, -1)
        default: .named("fed-up")
        }
    shot.inFront = { ctx in drawPump(t, ctx: ctx) }
    withCounter(&shot, t, headTop: sittingHeadTop)
    return shot
}

/// 6 to 12 s. He pumps the views up by hand, one per push, fed up, then frantic.
func pumping(_ t: Double) -> Shot {
    var shot = Shot()
    withBar(&shot, t)
    shot.camera = blowupCamera
    shot.camera.zoom = blowupZoom(t)
    for at in BlowupCue.pumps {
        shot.camera.zoom += punch(t, at, at >= BlowupCue.frantic ? 0.04 : 0.02)
        if at >= BlowupCue.frantic { shot.shake += shake(t, at, 4) }
    }
    let eyes = t < BlowupCue.frantic ? "fed-up" : "hunting"
    shot.pose = Pose(sprite: "cat-pump-\(eyes)-\(BlowupCue.pushed(t) ? 1 : 0)")
    // The pump is in his sprite, so only the hose is drawn here.
    shot.inFront = { ctx in drawHose(to: home + 12 * spritePixel, ctx: ctx) }
    withCounter(&shot, t, headTop: sittingHeadTop)
    return shot
}

/// The top of his head when he sits, in points.
let sittingHeadTop = ground - 26 * spritePixel

/// 12 to 13 s. The counter pops in over his head. He looks up at it, does a double take at the camera, and snaps
/// back, wide-eyed.
func climbing(_ t: Double) -> Shot {
    var shot = Shot()
    withBar(&shot, t)
    shot.camera = blowupCamera
    shot.camera.zoom = blowupZoom(t) + punch(t, BlowupCue.snapBack, 0.15)
    shot.pose.eyes = t < BlowupCue.doubleTake ? .gaze(0, -1) : .gaze(0, 0)
    if t >= BlowupCue.snapBack {
        shot.pose = Pose(eyes: .named("hunting"), lift: hop(t - BlowupCue.snapBack, height: 3))
    }
    shot.inFront = { ctx in drawPump(t, ctx: ctx) }
    withCounter(&shot, t, headTop: sittingHeadTop)
    return shot
}

/// 13 to 13.5 s. The hush: he gets out his phone and refreshes it on every quarter-beat, and the numbers jump.
func refreshing(_ t: Double) -> Shot {
    var shot = Shot()
    withBar(&shot, t)
    shot.camera = blowupCamera
    shot.camera.zoom = blowupZoom(t)
    shot.night = 0.3 * clamp01((t - BlowupCue.phoneOut) / 0.2)
    shot.pose.eyes = .gaze(0, 1)
    let tapping = BlowupCue.taps.contains { t - $0 >= 0 && t - $0 < 0.06 }
    for at in BlowupCue.taps { shot.camera.zoom += punch(t, at, 0.04) }
    shot.inFront = { ctx in
        drawPump(t, ctx: ctx)
        drawSprite("cat-phone-\(tapping ? 1 : 0)", x: home, y: ground - 32 * spritePixel, ctx: ctx)
    }
    withCounter(&shot, t, headTop: sittingHeadTop)
    return shot
}

/// Where the dropped phone is: falling from his paws onto the Dock, then flung away by the boom.
func phoneSpot(_ t: Double) -> CGPoint {
    let held = CGPoint(x: home + 12 * spritePixel, y: ground - 15 * spritePixel)
    let onDock = ground - 10 * spritePixel
    if t < BlowupCue.boom {
        let since = max(0, t - BlowupCue.inflate)
        return CGPoint(x: held.x, y: min(held.y + 650 * since * since, onDock))
    }
    let since = t - BlowupCue.boom
    return CGPoint(x: held.x + 420 * since, y: onDock - 300 * since + 650 * since * since)
}

/// 13.5 to 14 s. He drops the phone and blows up like a balloon, a step at a time, then floats off the Dock,
/// shaking.
func inflating(_ t: Double) -> Shot {
    var shot = Shot()
    withBar(&shot, t)
    shot.catHidden = true
    shot.camera = blowupCamera
    shot.camera.zoom = blowupZoom(t) + ramp(t, BlowupCue.inflate, BlowupCue.boom, 0, 0.12, easeIn)
    shot.shake = ramp(t, BlowupCue.inflate, BlowupCue.boom, 0, 6, easeIn)
    shot.night = 0.3
    let scale = blowupScale(t)
    let lift = blowupLift(t)
    let u = clamp01((t - BlowupCue.inflate) / (BlowupCue.boom - BlowupCue.inflate))
    // The shake goes from a shiver to a rattle, in whole sprite pixels.
    let jitter = (sin(t * 90) * (0.4 + 1.4 * u)).rounded() * spritePixel
    let phone = phoneSpot(t)
    shot.inFront = { ctx in
        drawPump(t, ctx: ctx)
        drawSprite("blowup-phone", x: phone.x, y: phone.y, ctx: ctx)
        // The shadow shrinks as he floats up.
        let shadow = 24 * spritePixel * scale.x * (1 - lift / 40)
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
        ctx.fill(
            CGRect(x: home + 16 * spritePixel - shadow / 2, y: ground - spritePixel, width: shadow, height: spritePixel)
        )
        for pixel in blowupPixels {
            let spot = blowupSpot(pixel, scale: scale, lift: lift)
            ctx.setFillColor(pixel.colour)
            // A hair oversized, so no seams show between pixels at an in-between size.
            ctx.fill(
                CGRect(
                    x: spot.x + jitter, y: spot.y, width: spritePixel * scale.x + 0.3,
                    height: spritePixel * scale.y + 0.3))
        }
    }
    withCounter(&shot, t, headTop: ground - lift - 26 * spritePixel * scale.y)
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
        var size = spritePixel * lerp(1.6, 1, clamp01((t - BlowupCue.boom) / 0.2))
        let start = BlowupCue.rowStart(pixel.y)
        if t >= start {
            let u = easeInOut(clamp01((t - start) / 0.35))
            let target = blowupSpot(pixel)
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
    let phone = phoneSpot(t)
    shot.inFront = { ctx in
        drawPump(t, ctx: ctx)
        drawSprite("blowup-phone", x: phone.x, y: phone.y, ctx: ctx)
        drawScattered(t, ctx: ctx)
    }
    return shot
}

/// 19 to 20 s. Whole again, he turns back to the bar and winds up the swat that lands on the first frame.
func again(_ t: Double) -> Shot {
    var shot = Shot()
    withBar(&shot, t)
    shot.camera = blowupCamera
    // Still starry-eyed as he comes back together, then back to business.
    if t < BlowupCue.whole + 0.5 {
        shot.pose.eyes = .named("hearts")
        shot.pose.mouth = "tongue"
    } else {
        shot.pose.eyes = .gaze(-1, 0)
    }
    if let swat = barSwat(t, at: duration) { shot.pose = swat }
    return shot
}

func blowupScene(_ t: Double) -> Shot {
    switch t {
    case ..<BlowupCue.blips[0]: patting(t)
    case ..<BlowupCue.pumps[0]: waiting(t)
    case ..<BlowupCue.climb: pumping(t)
    case ..<BlowupCue.phoneOut: climbing(t)
    case ..<BlowupCue.inflate: refreshing(t)
    case ..<BlowupCue.boom: inflating(t)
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
        // The pump lands with a knock, then puffs on every push, with a tiny blip for each view it buys.
        bonk(BlowupCue.pumpLands)
        tick(BlowupCue.pumpLands, gain: 0.3)
        for (i, at) in BlowupCue.pumps.enumerated() {
            whoosh(at, length: at >= BlowupCue.frantic ? 0.09 : 0.14, gain: 0.3)
            blip(at + 0.05, i % 2 == 0 ? 84 : 79, gain: 0.05)
        }
        // A blip climbing the scale each time the views jump, and a pop for each new notification.
        for (i, views) in BlowupCue.climbViews.enumerated() {
            blip(views.at, 72 + 2 * i, gain: 0.08 + 0.012 * Double(i))
        }
        for badge in BlowupCue.badges { pop(badge.at, 1.3) }
        // The double take's snap back, and the phone: a tap for each refresh, then a clatter as it lands.
        pop(BlowupCue.snapBack, 0.7)
        for at in BlowupCue.taps { click(at) }
        tick(BlowupCue.inflate + 0.18, gain: 0.3)
        tick(BlowupCue.inflate + 0.24, gain: 0.15)
        // The inflating: a whine rising to the drop, wobbling faster as it goes.
        var phase = 0.0
        let swell = BlowupCue.boom - BlowupCue.inflate
        track.add(at: BlowupCue.inflate, length: swell, gain: 0.1) { u in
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
