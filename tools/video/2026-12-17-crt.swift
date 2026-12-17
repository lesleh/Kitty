// The CRT video, made 2026-12-17: why pixel art looks too sharp on today's screens. Ginger's real sit sprite opens
// split down the middle, crisp squares against a CRT. On the Dock his face is hard squares, then a TV's beam paints
// them over as glowing lines, and up close those lines are red, green and blue stripes. A TV switches on with him
// filling its screen, and on the drop the camera pushes through the glass into him, to the split screen of frame 0.
//
// The CRT is simulated in linear light, after the model in the brief: a blur along each line, a beam across each line
// that widens as it brightens, an aperture grille, a bloom, and a curved screen. The look is pushed past the model,
// for a softer, glowier TV than a real one. One sprite pixel is one scanline.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Why pixel art looks too sharp now, and how ginger would have looked on a CRT.
struct CrtVideo: Video {
    let name = "crt"
    #if PICTURE
    func scene(_ t: Double) -> Shot { crtScene(t) }
    var captions: [(Double, String)] { crtCaptionLines }
    var pixelCaptions: PixelCaptions? { crtPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.crt() }
    #endif
}

/// Every moment the picture and the sound share, in seconds.
enum CrtCue {
    /// Frame 0 is a split screen, LCD against CRT. The divider snaps to a new place on each half-beat.
    static let snaps = [0.5, 1.0, 1.5]
    /// A hard cut to ginger on the Mac Dock, then a snap zoom into his face.
    static let dock = 2.0
    static let zoom = 3.0
    static let zoomLength = 0.35
    /// A match cut to the same squares, which a TV's beam paints over as glowing lines, faster and faster.
    static let beam = 4.0
    static let painted = 5.5
    /// Bar 5: the stripes snap on, and the camera pushes in to his eye.
    static let grille = 8.0
    static let inEye = 9.5
    /// A TV switches on with him filling its screen, then a slow push in, held through the hush.
    static let tv = 10.0
    static let push = 11.5
    /// The drop: the push through the glass into him.
    static let payoff = Music.drop
    static let question = 17.0
    static let landed = 18.0
    /// The divider slides back in from the left, to frame 0.
    static let slide = 19.5
}

#if PICTURE

// MARK: - The TV's picture

/// The TV's picture, 320 by 240, one sprite pixel to a scanline, in sRGB values from 0 to 1.
struct CrtPicture {
    static let width = 320
    static let height = 240
    var pixels: [SIMD3<Float>]
}

/// Where ginger's 32-pixel frame sits on the TV, as in the brief's reference renders.
let crtCatOrigin = (x: 144.0, y: 150.0)
let crtBackground = CGColor(srgbRed: 30 / 255, green: 30 / 255, blue: 50 / 255, alpha: 1)

/// Draws a TV picture with `draw`, in TV pixels with y going down, over the background, and reads it back.
func crtPicture(_ draw: (CGContext) -> Void) -> CrtPicture {
    let (w, h) = (CrtPicture.width, CrtPicture.height)
    let ctx = CGContext(
        data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.translateBy(x: 0, y: Double(h))
    ctx.scaleBy(x: 1, y: -1)
    ctx.interpolationQuality = .none
    ctx.setFillColor(crtBackground)
    ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
    draw(ctx)
    let bytes = ctx.data!.assumingMemoryBound(to: UInt8.self)
    let pixels = (0..<w * h).map { i in
        SIMD3<Float>(Float(bytes[i * 4]), Float(bytes[i * 4 + 1]), Float(bytes[i * 4 + 2])) / 255
    }
    return CrtPicture(pixels: pixels)
}

/// The CRT's copy of the open eyes, with their corners shaded in between colours, so the glow rounds them off.
let crtEyes = loadImage(repo.appendingPathComponent("tools/video/crt/cat-eyes-open-middle-middle-crt.png"))

/// Ginger sitting, from the app's sprite with the open eyes laid over it, as the install video draws him.
func crtDrawGinger(_ ctx: CGContext, eyes: CGImage = sprite(Coat.ginger.face("eyes-open-middle-middle"))) {
    let (x, y) = crtCatOrigin
    drawImage(sprite("cat-ginger-sit-0"), in: CGRect(x: x, y: y, width: 32, height: 32), ctx: ctx)
    for eyeX in [9.0, 18.0] {
        let rect = CGRect(x: x + eyeX, y: y + 10, width: Double(eyes.width), height: Double(eyes.height))
        drawImage(eyes, in: rect, ctx: ctx)
    }
}

// MARK: - The signal

/// The cumulative normal distribution.
func crtPhi(_ z: Double) -> Double { 0.5 * (1 + erf(z / 2.0.squareRoot())) }

/// How much of pixel `j` lands at `u` when each pixel is a block, blurred by a Gaussian `sigma` pixels wide.
func crtBlockWeight(_ j: Int, _ u: Double, _ sigma: Double) -> Double {
    crtPhi((Double(j) + 1 - u) / sigma) - crtPhi((Double(j) - u) / sigma)
}

/// A picture as the TV's gun receives it: each line sampled `steps` times a pixel after a slight blur along the line,
/// in linear light. The LCD's squares come from their own picture, so the CRT's can be shaded for the glow.
/// How far each pixel smears along its line, in pixels. Wider than a real TV's, so the lines' ends round off.
let crtBleed = 0.3

struct CrtSignal {
    static let steps = 16
    /// The picture in linear light, for the LCD's squares.
    let light: [SIMD3<Float>]
    let samples: [SIMD3<Float>]

    init(lcd: CrtPicture, crt picture: CrtPicture) {
        let (w, h, steps) = (CrtPicture.width, CrtPicture.height, Self.steps)
        let linear = { (c: SIMD3<Float>) in SIMD3(powf(c.x, 2.2), powf(c.y, 2.2), powf(c.z, 2.2)) }
        let light = picture.pixels.map(linear)
        var samples = [SIMD3<Float>](repeating: .zero, count: w * h * steps)
        samples.withUnsafeMutableBufferPointer { out in
            let out = out
            DispatchQueue.concurrentPerform(iterations: h) { line in
                for s in 0..<w * steps {
                    let u = (Double(s) + 0.5) / Double(steps)
                    let j0 = Int(u)
                    var sum = SIMD3<Float>.zero
                    for j in max(0, j0 - 2)...min(w - 1, j0 + 2) {
                        sum += light[line * w + j] * Float(crtBlockWeight(j, u, crtBleed))
                    }
                    out[line * w * steps + s] = sum
                }
            }
        }
        self.light = lcd.pixels.map(linear)
        self.samples = samples
    }

    /// The signal `u` TV pixels along line `line`. Black off the screen.
    @inline(__always) func at(_ u: Double, _ line: Int) -> SIMD3<Float> {
        let n = CrtPicture.width * Self.steps
        let p = u * Double(Self.steps) - 0.5
        let i = Int(p.rounded(.down))
        guard i >= -1 && i < n else { return .zero }
        let f = Float(p - Double(i))
        let row = line * n
        let a = i >= 0 ? samples[row + i] : .zero
        let b = i + 1 < n ? samples[row + i + 1] : .zero
        return a + (b - a) * f
    }

    /// The picture's colour at a TV point, in linear light, or nil off the screen.
    @inline(__always) func pixel(_ u: Double, _ v: Double) -> SIMD3<Float>? {
        guard u >= 0, v >= 0, u < Double(CrtPicture.width), v < Double(CrtPicture.height) else { return nil }
        return light[Int(v) * CrtPicture.width + Int(u)]
    }
}

let crtSignal = CrtSignal(lcd: crtPicture { crtDrawGinger($0) }, crt: crtPicture { crtDrawGinger($0, eyes: crtEyes) })

// MARK: - Drawing the screen

/// How the CRT draws, after the brief's model.
struct CrtLook {
    /// How much a line's beam widens with its brightness: 0.17 in the model, more here for a fuller glow.
    var grow = 0.22
    /// The aperture grille, from none to full.
    var grille = 1.0
    /// How far a stripe dims the 2 colours it is not, at full grille.
    var shade = 0.6
    /// The share of each stripe that is the dark gap beside it, for the close-ups of the grille.
    var gap = 0.0
    var bloom = 0.15
    /// The curve of the glass, and the dimming towards its edges, for shots of the whole screen.
    var curve = 0.0
    var vignette = 0.0
    /// The lines the beam has painted, counted from the top of the screen: whole lines, then part of the next, swept
    /// from `sweep.lowerBound` to `sweep.upperBound` in TV pixels. Nil when every line is painted. Lines not painted
    /// yet show the LCD's squares.
    var painted: Double? = nil
    var sweep = 0.0...Double(CrtPicture.width)
    /// The part of the TV's picture the glass shows, in TV pixels. The curve bulges it about its middle.
    var screen = CGRect(x: 0, y: 0, width: CrtPicture.width, height: CrtPicture.height)

    /// Where a TV point's light comes from once the glass bulges the picture, and its distance from the glass's middle
    /// squared, with the glass's edges at 1.
    @inline(__always) func curved(_ u: Double, _ v: Double) -> (Double, Double, Double) {
        let (cx, cy) = (screen.midX, screen.midY)
        let (hw, hh) = (screen.width / 2, screen.height / 2)
        let nu = (u - cx) / hw
        let nv = (v - cy) / hh
        let r2 = nu * nu + nv * nv
        guard curve > 0 else { return (u, v, r2) }
        let f = 1 + curve * r2
        return (cx + nu * f * hw, cy + nv * f * hh, r2)
    }

    /// How far inside the bulged picture a TV point is, in TV pixels: negative outside it.
    func inside(_ u: Double, _ v: Double) -> Double {
        let (uu, vv, _) = curved(u, v)
        return min(uu - screen.minX, screen.maxX - uu, vv - screen.minY, screen.maxY - vv)
    }

    /// Whether the beam has painted line `line` as far as `u`.
    func hasPainted(_ line: Int, _ u: Double) -> Bool {
        guard let painted else { return true }
        let whole = Int(painted.rounded(.down))
        if line != whole { return line < whole }
        return u <= lerp(sweep.lowerBound, sweep.upperBound, painted - Double(whole))
    }
}

/// How each part of the frame draws the picture.
enum CrtMode {
    /// Each pixel a hard square, as an LCD draws it.
    case lcd
    case crt(CrtLook)
}

/// Where the TV's picture sits in the frame.
struct CrtView {
    /// The TV point in the middle of the view, in TV pixels.
    var centre: CGPoint
    /// Video pixels per TV pixel.
    var scale: Double
    /// Where the centre lands in the frame, in video pixels.
    var at: CGPoint

    func tv(_ x: Double, _ y: Double) -> (Double, Double) {
        (centre.x + (x - at.x) / scale, centre.y + (y - at.y) / scale)
    }
    func video(_ u: Double, _ v: Double) -> CGPoint {
        CGPoint(x: at.x + (u - centre.x) * scale, y: at.y + (v - centre.y) * scale)
    }

    /// A zoom from `a` to `b` that holds still the TV point `fixed`, which slides from where `a` shows it to where `b`
    /// does. The scale changes evenly on a log scale.
    static func zoom(_ a: CrtView, _ b: CrtView, fixed: CGPoint, _ u: Double) -> CrtView {
        let scale = exp(lerp(log(a.scale), log(b.scale), u))
        let at = lerp(a.video(fixed.x, fixed.y), b.video(fixed.x, fixed.y), u)
        return CrtView(centre: fixed, scale: scale, at: at)
    }
}

/// The share of a span of the screen, in TV pixels, that each colour's stripes of the grille light, with `gap` of
/// each stripe left dark. A stripe is an eighth of a pixel wide, so 3 stripes make a little under half a pixel.
@inline(__always) func crtStripes(_ a: Double, _ b: Double, gap: Double) -> SIMD3<Float> {
    let stripe = 1.0 / 8
    let period = 3 * stripe
    let lit = stripe * (1 - gap)
    func covered(_ x: Double, _ c: Double) -> Double {
        let n = (x / period).rounded(.down)
        return n * lit + min(max(x - n * period - (c + gap / 2) * stripe, 0), lit)
    }
    let span = b - a
    return SIMD3(
        Float((covered(b, 0) - covered(a, 0)) / span), Float((covered(b, 1) - covered(a, 1)) / span),
        Float((covered(b, 2) - covered(a, 2)) / span))
}

/// The light the CRT gives off at a TV point, in linear light: the 4 nearest lines' beams added up, each a Gaussian
/// across the line that widens as the line brightens, then the grille.
@inline(__always) func crtLight(_ signal: CrtSignal, _ u: Double, _ v: Double, scale: Double, look: CrtLook)
    -> SIMD3<Float>
{
    // Where the beam has not painted yet, the LCD's square still shows.
    if look.painted != nil && !look.hasPainted(Int(v.rounded(.down)), u) { return signal.pixel(u, v) ?? .zero }
    // The glass's curve: the picture bulges, so the screen's corners fall outside it.
    let curved = look.curved
    // Shots wider than 8 video pixels a line take several samples down each pixel, so the lines do not shimmer.
    let samples = scale < 8 ? min(4, Int((8 / scale).rounded(.up))) : 1
    var sum = SIMD3<Float>.zero
    for s in 0..<samples {
        let (uu, vv, _) = curved(u, v + ((Double(s) + 0.5) / Double(samples) - 0.5) / scale)
        guard uu >= look.screen.minX, uu < look.screen.maxX, vv >= look.screen.minY, vv < look.screen.maxY else {
            continue
        }
        let n = Int((vv - 0.5).rounded(.down))
        for line in max(0, n - 1)...min(CrtPicture.height - 1, n + 2) where look.hasPainted(line, uu) {
            let l = signal.at(uu, line)
            let d = Float(vv - (Double(line) + 0.5))
            let sigma = 0.15 + Float(look.grow) * l
            let spread = -d * d / 2
            let beam = SIMD3(
                expf(spread / (sigma.x * sigma.x)), expf(spread / (sigma.y * sigma.y)),
                expf(spread / (sigma.z * sigma.z)))
            sum += l * beam * 1.05
        }
    }
    sum /= Float(samples)
    let (cu, _, r2) = curved(u, v)
    if look.grille > 0 {
        // Each colour's own stripes pass it whole, the others' dim it, and the gaps block it.
        let shade = Float(1 - look.grille * (1 - look.shade))
        let gap = look.grille * look.gap
        let gain = 3 / (Float(1 - gap) * (1 + 2 * shade))
        let cover = crtStripes(cu - 0.5 / scale, cu + 0.5 / scale, gap: gap)
        let lit = cover.x + cover.y + cover.z
        sum *= gain * (cover + (SIMD3(repeating: lit) - cover) * shade)
    }
    if look.vignette > 0 { sum *= Float(max(0, 1 - look.vignette * r2 * r2)) }
    return sum
}

/// Scratch space for drawing the screen, kept between frames.
final class CrtBuffers {
    let size = videoWidth * videoHeight
    let light: UnsafeMutablePointer<SIMD3<Float>>
    /// Which pixels the CRT drew, and so glow.
    let glows: UnsafeMutablePointer<Bool>
    /// How much of each pixel the picture covers: less at the soft edge of a curved picture, none outside it.
    let cover: UnsafeMutablePointer<Float>
    let rgba: UnsafeMutablePointer<UInt8>
    let quarter: UnsafeMutablePointer<SIMD3<Float>>
    let spare: UnsafeMutablePointer<SIMD3<Float>>

    init() {
        light = .allocate(capacity: size)
        glows = .allocate(capacity: size)
        cover = .allocate(capacity: size)
        rgba = .allocate(capacity: size * 4)
        quarter = .allocate(capacity: size / 16 + videoWidth + videoHeight)
        spare = .allocate(capacity: size / 16 + videoWidth + videoHeight)
    }
}

let crtBuffers = CrtBuffers()

/// Blurs a `w` by `h` buffer with 3 box blurs each way, near enough a Gaussian `radius` pixels wide.
func crtBlur(_ buffer: UnsafeMutablePointer<SIMD3<Float>>, _ w: Int, _ h: Int, radius: Int) {
    let spare = crtBuffers.spare
    let width = Float(2 * radius + 1)
    // Rows, then columns: each pass a running sum along the line, with the ends held.
    for (lines, length, along, across) in [(h, w, 1, w), (w, h, w, 1)] {
        for _ in 0..<3 {
            DispatchQueue.concurrentPerform(iterations: lines) { line in
                let start = line * across
                var sum = SIMD3<Float>.zero
                for i in -radius...radius { sum += buffer[start + min(max(i, 0), length - 1) * along] }
                for i in 0..<length {
                    spare[start + i * along] = sum / width
                    let next = min(i + radius + 1, length - 1)
                    let last = max(i - radius, 0)
                    sum += buffer[start + next * along] - buffer[start + last * along]
                }
            }
            buffer.update(from: spare, count: w * h)
        }
    }
}

/// The TV's picture through `view`, drawn for the part of the frame in `rect`: `left` left of `divider`, and `right`
/// from it. Nil when the rectangle is off the frame.
func crtImage(
    _ signal: CrtSignal, view: CrtView, rect: CGRect, left: CrtMode, right: CrtMode? = nil,
    divider: Double = .infinity
) -> (image: CGImage, rect: CGRect)? {
    let x0 = max(0, Int(rect.minX.rounded(.down)))
    let y0 = max(0, Int(rect.minY.rounded(.down)))
    let x1 = min(videoWidth, Int(rect.maxX.rounded(.up)))
    let y1 = min(videoHeight, Int(rect.maxY.rounded(.up)))
    guard x1 > x0 && y1 > y0 else { return nil }
    let (w, h) = (x1 - x0, y1 - y0)
    let buffers = crtBuffers
    let right = right ?? left
    DispatchQueue.concurrentPerform(iterations: h) { row in
        let y = Double(y0 + row) + 0.5
        for column in 0..<w {
            let x = Double(x0 + column) + 0.5
            let (u, v) = view.tv(x, y)
            let i = row * w + column
            switch x < divider ? left : right {
            case .lcd:
                buffers.light[i] = signal.pixel(u, v) ?? .zero
                buffers.glows[i] = false
                buffers.cover[i] = 1
            case .crt(let look):
                buffers.light[i] = crtLight(signal, u, v, scale: view.scale, look: look)
                buffers.glows[i] = true
                // A curved picture's edge fades over a pixel and a half, onto whatever is behind it.
                buffers.cover[i] =
                    look.curve > 0 ? Float(min(max(look.inside(u, v) * view.scale / 1.5 + 0.5, 0), 1)) : 1
            }
        }
    }

    // The bloom: a quarter-size copy of the CRT's light, blurred, added back faintly.
    let bloom: Double =
        switch (left, right) {
        case (.crt(let look), _), (_, .crt(let look)): look.bloom
        default: 0
        }
    if bloom > 0 {
        let (qw, qh) = ((w + 3) / 4, (h + 3) / 4)
        let quarter = buffers.quarter
        DispatchQueue.concurrentPerform(iterations: qh) { qy in
            for qx in 0..<qw {
                var sum = SIMD3<Float>.zero
                for y in qy * 4..<min(h, qy * 4 + 4) {
                    for x in qx * 4..<min(w, qx * 4 + 4) where buffers.glows[y * w + x] {
                        sum += buffers.light[y * w + x]
                    }
                }
                quarter[qy * qw + qx] = sum / 16
            }
        }
        crtBlur(quarter, qw, qh, radius: max(1, Int((0.6 * view.scale + 3).rounded())))
        DispatchQueue.concurrentPerform(iterations: h) { y in
            let fy = min(max((Double(y) + 0.5) / 4 - 0.5, 0), Double(qh - 1))
            let y0 = Int(fy)
            let y1 = min(y0 + 1, qh - 1)
            let ty = Float(fy - Double(y0))
            for x in 0..<w where buffers.glows[y * w + x] {
                let fx = min(max((Double(x) + 0.5) / 4 - 0.5, 0), Double(qw - 1))
                let x0 = Int(fx)
                let x1 = min(x0 + 1, qw - 1)
                let tx = Float(fx - Double(x0))
                let top = quarter[y0 * qw + x0] * (1 - tx) + quarter[y0 * qw + x1] * tx
                let bottom = quarter[y1 * qw + x0] * (1 - tx) + quarter[y1 * qw + x1] * tx
                buffers.light[y * w + x] += (top * (1 - ty) + bottom * ty) * Float(bloom)
            }
        }
    }

    DispatchQueue.concurrentPerform(iterations: h) { row in
        for column in 0..<w {
            let i = row * w + column
            let c = crtShoulder(buffers.light[i])
            let a = buffers.cover[i]
            buffers.rgba[i * 4] = UInt8(powf(c.x, 1 / 2.2) * a * 255 + 0.5)
            buffers.rgba[i * 4 + 1] = UInt8(powf(c.y, 1 / 2.2) * a * 255 + 0.5)
            buffers.rgba[i * 4 + 2] = UInt8(powf(c.z, 1 / 2.2) * a * 255 + 0.5)
            buffers.rgba[i * 4 + 3] = UInt8(a * 255 + 0.5)
        }
    }
    let data = Data(bytes: buffers.rgba, count: w * h * 4) as CFData
    guard
        let image = CGImage(
            width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: CGDataProvider(data: data)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    else { return nil }
    return (image, CGRect(x: x0, y: y0, width: w, height: h))
}

/// Rolls bright light off softly towards white, so glowing highlights keep their shape instead of clipping flat.
@inline(__always) func crtShoulder(_ light: SIMD3<Float>) -> SIMD3<Float> {
    let knee: Float = 0.75
    var out = light.clamped(lowerBound: .zero, upperBound: SIMD3(repeating: knee))
    for k in 0..<3 where light[k] > knee {
        out[k] = knee + (1 - knee) * (1 - expf(-(light[k] - knee) / (1 - knee)))
    }
    return out
}

let crtFullFrame = CGRect(x: 0, y: 0, width: width, height: height)

/// Draws the picture over the whole frame, with the divider and its labels when there are 2 modes.
func crtDrawCloseUp(view: CrtView, left: CrtMode, right: CrtMode? = nil, divider: Double = .infinity, ctx: CGContext) {
    if let drawn = crtImage(crtSignal, view: view, rect: crtFullFrame, left: left, right: right, divider: divider) {
        ctx.interpolationQuality = .none
        drawImage(drawn.image, in: drawn.rect, ctx: ctx)
    }
    if right != nil && divider > -20 && divider < width + 20 { crtDrawDivider(divider, ctx: ctx) }
}

/// The split screen's divider: a cream bar down the frame, with a pixel label either side of it.
func crtDrawDivider(_ x: Double, ctx: CGContext) {
    ctx.setFillColor(pixelPlum.copy(alpha: 0.6)!)
    ctx.fill(CGRect(x: x - 1, y: 0, width: 8, height: height))
    ctx.setFillColor(pixelCream)
    ctx.fill(CGRect(x: x - 3, y: 0, width: 6, height: height))
    let px = 5.0
    let top = 1400.0
    for (text, onLeft) in [("LCD", true), ("CRT", false)] {
        let textWidth = pixelTextWidth(text, px: px)
        let box = CGRect(
            x: onLeft ? x - 24 - textWidth - 32 : x + 24, y: top, width: textWidth + 32, height: 9 * px + 22)
        ctx.setFillColor(pixelPlum)
        ctx.addPath(pixelBoxPath(box, step: px))
        ctx.fillPath()
        ctx.setFillColor(pixelCream)
        ctx.addPath(pixelBoxPath(box.insetBy(dx: px, dy: px), step: px))
        ctx.fillPath()
        drawPixelText(text, at: CGPoint(x: box.minX + 16, y: box.minY + 11 + px), px: px, colour: pixelPlum, ctx: ctx)
    }
}

/// The glowing spot where the beam is, in video pixels.
func crtDrawBeamSpot(at point: CGPoint, radius: Double, ctx: CGContext) {
    let glow = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [
            CGColor(gray: 1, alpha: 1), CGColor(srgbRed: 0.7, green: 0.85, blue: 1, alpha: 0.5),
            CGColor(srgbRed: 0.5, green: 0.7, blue: 1, alpha: 0),
        ] as CFArray, locations: [0, 0.25, 1])!
    ctx.saveGState()
    ctx.setBlendMode(.plusLighter)
    ctx.drawRadialGradient(glow, startCenter: point, startRadius: 0, endCenter: point, endRadius: radius, options: [])
    ctx.restoreGState()
}

/// A shot that is all the video's own drawing, on black.
func crtShot(_ body: @escaping (CGContext) -> Void) -> Shot {
    var shot = Shot()
    shot.catHidden = true
    shot.draw(.screen) { ctx in
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        ctx.fill(crtFullFrame)
        body(ctx)
    }
    return shot
}

// MARK: - Shots

/// The shots' framings.
enum CrtFrame {
    /// The whole cat, as on frame 0. 24 video pixels a TV pixel makes each stripe of the grille 3 video pixels wide.
    static let cat = CrtView(centre: CGPoint(x: 160, y: 166), scale: 24, at: CGPoint(x: 540, y: 930))
    /// His face, for the squares and the beam.
    static let face = CrtView(centre: CGPoint(x: 160, y: 159), scale: 60, at: CGPoint(x: 540, y: 960))
    /// His left eye, for the stripes.
    static let eye = CrtView(centre: CGPoint(x: 155.5, y: 162.5), scale: 220, at: CGPoint(x: 540, y: 960))
    /// The TV, which shows a 60 by 45 pixel part of the picture round him. 16 video pixels a TV pixel makes each
    /// stripe 2 video pixels wide.
    static let tv = CrtView(centre: CGPoint(x: 160, y: 165), scale: 16, at: CGPoint(x: 540, y: 880))
    static let glass = CGRect(x: 130, y: 142.5, width: 60, height: 45)
    /// The face's slow push in, once the beam has painted it.
    static func faceScale(_ t: Double) -> Double {
        face.scale * (1 + 0.12 * easeInOut(clamp01((t - CrtCue.painted) / (CrtCue.grille - CrtCue.painted))))
    }
}

/// The divider in the opening: in the middle on frame 0, then snapping across on each half-beat.
func crtOpeningDivider(_ t: Double) -> Double {
    let stops = [540.0, 330, 750, 540]
    guard let i = CrtCue.snaps.lastIndex(where: { $0 <= t }) else { return stops[0] }
    return lerp(stops[i], stops[i + 1], easeOutBack(clamp01((t - CrtCue.snaps[i]) / 0.14)))
}

func crtOpening(_ t: Double) -> Shot {
    crtShot { ctx in
        crtDrawCloseUp(view: CrtFrame.cat, left: .lcd, right: .crt(CrtLook()), divider: crtOpeningDivider(t), ctx: ctx)
    }
}

/// Ginger on the Mac Dock, crisp, then a snap zoom into his face that ends on the face framing in sprite pixels.
func crtDock(_ t: Double) -> Shot {
    var shot = Shot()
    shot.pose = Pose(eyes: .gaze(0, 0))
    let pointsPerScreenPixel = width / screen.width
    let faceZoom = CrtFrame.face.scale / (spritePixel * pointsPerScreenPixel)
    // The face's middle, in desktop points, and the opening camera's height.
    let face = CGPoint(
        x: home + spritePixel * (CrtFrame.face.centre.x - crtCatOrigin.x),
        y: ground - 32 * spritePixel + spritePixel * (CrtFrame.face.centre.y - crtCatOrigin.y))
    let openingMiddle = ground - (opening.feet - height / 2) / (pointsPerScreenPixel * opening.zoom)
    let u = easeInOut(clamp01((t - CrtCue.zoom) / CrtCue.zoomLength))
    let zoom = exp(lerp(log(opening.zoom), log(faceZoom), u))
    shot.camera = Camera(
        x: lerp(opening.x, face.x, u), zoom: zoom, below: opening.below, middle: lerp(openingMiddle, face.y, u))
    return shot
}

/// The beam paints the squares over as glowing lines, faster and faster, then a slow push in.
func crtBeam(_ t: Double) -> Shot {
    var view = CrtFrame.face
    view.scale = CrtFrame.faceScale(t)
    let (left, top) = view.tv(0, 0)
    let (right, bottom) = view.tv(width, height)
    // The lines above his ears are only background, so the beam starts just above them, clear of the caption.
    let first = max(top.rounded(.down), crtCatOrigin.y + 2)
    let lines = bottom.rounded(.up) - first
    var look = CrtLook()
    look.grille = 0
    let progress = clamp01((t - CrtCue.beam) / (CrtCue.painted - CrtCue.beam))
    if progress < 1 {
        look.painted = first + lines * progress * progress
        look.sweep = left...right
    }
    return crtShot { ctx in
        crtDrawCloseUp(view: view, left: .crt(look), ctx: ctx)
        if let painted = look.painted {
            let line = painted.rounded(.down)
            let spot = view.video(lerp(left, right, painted - line), line + 0.5)
            crtDrawBeamSpot(at: spot, radius: view.scale * 0.9, ctx: ctx)
        }
    }
}

/// The stripes snap on, and the camera pushes in to his eye.
func crtStripes(_ t: Double) -> Shot {
    var face = CrtFrame.face
    face.scale = CrtFrame.faceScale(CrtCue.grille)
    let u = easeInOut(clamp01((t - CrtCue.grille - 0.1) / (CrtCue.inEye - CrtCue.grille - 0.1)))
    let view = CrtView.zoom(face, CrtFrame.eye, fixed: CrtFrame.eye.centre, u)
    var look = CrtLook()
    look.grille = easeOut(clamp01((t - CrtCue.grille) / 0.08))
    // Close up, the stripes deepen and part, so each colour reads on its own.
    let close = clamp01(log(view.scale / 70) / log(CrtFrame.eye.scale / 70))
    look.shade = lerp(0.6, 0.12, close)
    look.gap = 0.25 * close
    return crtShot { ctx in crtDrawCloseUp(view: view, left: .crt(look), ctx: ctx) }
}

/// The TV: it switches on, a line opening into the picture, then on the drop the camera pushes through the glass into
/// ginger and the divider slides in for the loop.
func crtTelly(_ t: Double) -> Shot {
    let zoom = easeInOut(clamp01((t - CrtCue.payoff) / (CrtCue.landed - CrtCue.payoff)))
    // A slow push in after the size has sunk in, held still through the hush.
    var tv = CrtFrame.tv
    tv.scale *= 1 + 0.1 * easeInOut(clamp01((t - CrtCue.push) / (Music.breakdown - CrtCue.push)))
    let view = CrtView.zoom(tv, CrtFrame.cat, fixed: CrtFrame.cat.centre, zoom)
    var look = CrtLook()
    look.curve = 0.12 * (1 - zoom)
    look.vignette = 0.5 * (1 - zoom)
    // The glass widens to the whole picture as the camera passes through it.
    let full = CGRect(x: 0, y: 0, width: CrtPicture.width, height: CrtPicture.height)
    let glass = CrtFrame.glass
    look.screen = CGRect(
        x: lerp(glass.minX, full.minX, zoom), y: lerp(glass.minY, full.minY, zoom),
        width: lerp(glass.width, full.width, zoom), height: lerp(glass.height, full.height, zoom))
    let on = t - CrtCue.tv
    let across = easeOut(clamp01(on / 0.12))
    let open = on < 0.12 ? 0.006 : lerp(0.006, 1, easeOut(clamp01((on - 0.12) / 0.3)))
    let lit = clamp01(on / 0.4)
    let divider =
        t < CrtCue.slide ? -Double.infinity : lerp(-20, width / 2, easeOut(clamp01((t - CrtCue.slide) / 0.5)))
    return crtShot { ctx in
        let a = view.video(look.screen.minX, look.screen.minY)
        let b = view.video(look.screen.maxX, look.screen.maxY)
        let screen = CGRect(x: a.x, y: a.y, width: b.x - a.x, height: b.y - a.y)
        // A dark room, lit by the screen.
        ctx.setFillColor(CGColor(srgbRed: 0.03, green: 0.03, blue: 0.045, alpha: 1))
        ctx.fill(crtFullFrame)
        let glow = CGGradient(
            colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
            colors: [
                CGColor(srgbRed: 0.2, green: 0.2, blue: 0.38, alpha: 0.55 * lit),
                CGColor(srgbRed: 0.2, green: 0.2, blue: 0.38, alpha: 0),
            ] as CFArray, locations: [0, 1])!
        let middle = CGPoint(x: screen.midX, y: screen.midY)
        ctx.drawRadialGradient(
            glow, startCenter: middle, startRadius: 0, endCenter: middle, endRadius: screen.width * 1.1, options: [])
        // No case and no glass: the curved picture floats in the dark room.
        if let drawn = crtImage(crtSignal, view: view, rect: screen, left: .lcd, right: .crt(look), divider: divider) {
            // Switching on, the picture opens from a line across the middle.
            let rect = CGRect(
                x: middle.x + (drawn.rect.minX - middle.x) * across, y: middle.y + (drawn.rect.minY - middle.y) * open,
                width: drawn.rect.width * across, height: drawn.rect.height * open)
            ctx.interpolationQuality = open < 1 || across < 1 ? .high : .none
            drawImage(drawn.image, in: rect, ctx: ctx)
            if on < 0.6 {
                // The flash lights only the picture's own curved shape.
                ctx.saveGState()
                ctx.setBlendMode(.plusLighter)
                ctx.beginTransparencyLayer(auxiliaryInfo: nil)
                ctx.setFillColor(CGColor(srgbRed: 0.85, green: 0.9, blue: 1, alpha: 0.6 * (1 - clamp01(on / 0.4))))
                ctx.fill(rect)
                ctx.setBlendMode(.destinationIn)
                drawImage(drawn.image, in: rect, ctx: ctx)
                ctx.endTransparencyLayer()
                ctx.restoreGState()
            }
        }
        if divider > -20 && divider < width + 20 { crtDrawDivider(divider, ctx: ctx) }
    }
}

func crtScene(_ t: Double) -> Shot {
    let cue = CrtCue.self
    switch t {
    case ..<cue.dock: return crtOpening(t)
    case ..<cue.beam: return crtDock(t)
    case ..<cue.grille: return crtBeam(t)
    case ..<cue.tv: return crtStripes(t)
    default: return crtTelly(t)
    }
}

// MARK: - Captions

let crtCaptionLines: [(Double, String)] = [
    (0, "pixel art was\nnever *this sharp*"),
    (CrtCue.dock, "on your screen\nhe's *squares*"),
    (CrtCue.beam, "old TVs drew\n*glowing lines*"),
    (CrtCue.grille, "up close: tiny\n*red green blue*"),
    (CrtCue.tv, "now put him on\na *real TV*"),
    (CrtCue.payoff, "how he *would*\nhave looked"),
    (CrtCue.question, "which look do\n*you* prefer?"),
]

/// The divider's snaps, the stripes, the TV switching on and the payoff knock the captions about.
let crtHits: [(at: Double, big: Bool)] =
    CrtCue.snaps.map { (at: $0, big: false) } + [
        (at: CrtCue.grille, big: true), (at: CrtCue.tv, big: true), (at: CrtCue.payoff, big: true),
    ]

let crtPixelCaptions = PixelCaptions(crtCaptionLines, hits: crtHits)

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// A thump, low and soft-edged, for a big change on the screen.
    func crtThump(_ at: Double, gain: Double = 0.8) {
        track.add(at: at, length: 0.35, gain: gain, glide(from: 150, to: 45, over: 0.3) >>> { $0 * exp(-$1 * 10) })
        tick(at, gain: 0.3)
    }

    /// The TV switching on: a thump, the degauss coil's hum dying away, and a crackle of static.
    func crtPowerOn(_ at: Double) {
        crtThump(at, gain: 0.9)
        var filter = LowPass()
        track.add(at: at + 0.02, length: 1.4, gain: 0.25) { u in
            let hum = square(u * 120) * 0.6 + square(u * 240) * 0.4
            return filter(hum, cutoff: 900) * min(1, u * 300) * exp(-u * 2.4)
        }
        var noise = Noise(state: seed)
        track.add(at: at, length: 0.6, gain: 0.12) { u in
            let n = noise.next()
            return n * n * n * exp(-u * 5)
        }
    }

    /// The divider's snaps, the zoom, the beam's lines ticking faster and faster, the stripes snapping on, the TV
    /// switching on, the zoom into ginger and the divider sliding back.
    func crt() {
        let cue = CrtCue.self
        for snap in cue.snaps { swipe(snap, gain: 0.55) }
        pop(cue.dock)
        whoosh(cue.zoom - 0.1, length: cue.zoomLength + 0.2, gain: 0.4)
        // A tick as the beam finishes each line, faster and faster, under a hum that rises with it.
        let lines = 24
        for k in 1...lines {
            tick(cue.beam + (cue.painted - cue.beam) * (Double(k) / Double(lines)).squareRoot(), gain: 0.14)
        }
        track.add(at: cue.beam, length: cue.painted - cue.beam, gain: 0.05) { u in
            let k = u / (cue.painted - cue.beam)
            return triangle(u * lerp(220, 660, k)) * min(1, u * 20) * min(1, (1 - k) * 30 + 0.2)
        }
        crtThump(cue.grille)
        whoosh(cue.grille, length: cue.inEye - cue.grille, gain: 0.3)
        crtPowerOn(cue.tv)
        whoosh(cue.payoff, length: cue.landed - cue.payoff, gain: 0.25)
        sparkle(cue.landed - 0.5)
        swipe(cue.slide, gain: 0.55)
    }
}

#endif
