// Filming a shot the way a camera would. A shot with a `Look` is drawn as layers: the wallpaper, the Dock, the
// cats and the cursor, and a foreground. Each layer has its own blur, for depth of field and focus pulls. Then the
// whole frame is graded, with bloom and grain. Text over the frame, such as subtitles, is drawn after the grade.

import AppKit
import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
import CoreText
import Foundation

// MARK: - The look of a shot

/// The colour of a shot: a gain and a lift for each channel, then saturation, contrast and exposure.
struct Grade {
    var gain = (1.0, 1.0, 1.0)
    var lift = (0.0, 0.0, 0.0)
    var saturation = 1.0
    var contrast = 1.0
    /// In stops.
    var exposure = 0.0

    static let dawn = Grade(
        gain: (1.03, 1.0, 0.95), lift: (0.035, 0.02, 0.05), saturation: 0.88, contrast: 1.04, exposure: -0.05)
    static let day = Grade(gain: (1.03, 1.0, 0.96), lift: (0.012, 0.012, 0.02), saturation: 1.06, contrast: 1.08)
    static let dusk = Grade(
        gain: (1.12, 0.96, 0.82), lift: (0.045, 0.012, 0.03), saturation: 0.92, contrast: 1.06, exposure: -0.3)
    /// The colour drained out, for the hush before the drop.
    static let drained = Grade(
        gain: (1.0, 1.0, 1.02), lift: (0.01, 0.01, 0.02), saturation: 0.2, contrast: 1.18, exposure: -0.2)

    /// A grade `u` of the way from `a` to `b`.
    static func mix(_ a: Grade, _ b: Grade, _ u: Double) -> Grade {
        let u = clamp01(u)
        func m(_ x: (Double, Double, Double), _ y: (Double, Double, Double)) -> (Double, Double, Double) {
            (lerp(x.0, y.0, u), lerp(x.1, y.1, u), lerp(x.2, y.2, u))
        }
        return Grade(
            gain: m(a.gain, b.gain), lift: m(a.lift, b.lift), saturation: lerp(a.saturation, b.saturation, u),
            contrast: lerp(a.contrast, b.contrast, u), exposure: lerp(a.exposure, b.exposure, u))
    }
}

/// How a shot is filmed. Blurs are radii in video pixels.
struct Look {
    var grade = Grade.day
    /// The wallpaper, magnified by `backgroundZoom` as a long lens would and moved by `backgroundShift` points,
    /// for parallax.
    var backgroundBlur = 0.0
    var backgroundZoom = 1.0
    var backgroundShift = CGPoint.zero
    var dockBlur = 0.0
    /// The cats and everything drawn with them.
    var subjectBlur = 0.0
    /// The cursor, when it is in a different focus from the cats. Nil keeps it with them.
    var cursorBlur: Double? = nil
    /// The main cat upside down in the Dock's glass.
    var reflection = true
    /// Drawn in video pixels in front of everything, such as a blurred edge of the Dock close to the lens.
    var foreground: ((CGContext) -> Void)? = nil
    var foregroundBlur = 0.0
    /// How much the brightest parts glow.
    var bloom = 0.25
    var grain = 0.07
    /// Sideways streaks on the wallpaper, in video pixels, for a fast pan.
    var backgroundStreak = 0.0
    /// How far the dark edges close in: 1 is the usual, 2 is tight around the middle.
    var vignette = 1.0
    /// The frame as a Game Boy's screen, outside a circle that keeps the colour. Nil keeps it all in colour.
    var gameBoy: GameBoy? = nil
}

/// A Game Boy's screen over the frame: 6-pixel blocks in 4 greens, about the Game Boy's 160 pixels across, with a
/// faint grid between them like its screen. Inside a circle of `clear` video pixels round `centre`, the frame keeps
/// its colour, with a pale ring at the edge.
struct GameBoy {
    var centre = CGPoint.zero
    var clear = 0.0
    /// Video pixels to a block.
    static let block = 6
    /// Darkest first, as RGB: the BGB emulator's greens, which have more contrast than the original screen's.
    static let greens: [(UInt8, UInt8, UInt8)] = [(8, 24, 32), (52, 104, 86), (136, 192, 112), (224, 248, 208)]
    /// For sprites: the brightness, from 0 to 1, where each green after the first starts. Flat, with no dither,
    /// so outlines stay dark and fur and cream keep their own shades.
    static let spriteSteps = [0.22, 0.5, 0.86]
    /// A 4 by 4 ordered dither, so the background's shades become even patterns rather than blotches.
    static let bayer: [[Double]] = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]].map {
        $0.map { ($0 + 0.5) / 16 }
    }
}

// MARK: - Editing

/// One shot in an edit, from `at` until the next shot starts.
struct Cut {
    let at: Double
    let shot: (Double) -> Shot
}

/// The shot the edit shows at `t`.
func edit(_ cuts: [Cut], _ t: Double) -> Shot {
    (cuts.last(where: { $0.at <= t }) ?? cuts[0]).shot(t)
}

/// The scene's time for edit time `t`, along straight lines between (edit time, scene time) keys. A flatter line
/// is slow motion, a flat one a freeze frame. Before the first key and after the last, time runs at normal speed.
func remap(_ t: Double, _ keys: [(Double, Double)]) -> Double {
    guard let first = keys.first, let last = keys.last else { return t }
    if t <= first.0 { return first.1 + (t - first.0) }
    for (a, b) in zip(keys, keys.dropFirst()) where t <= b.0 {
        return lerp(a.1, b.1, (t - a.0) / (b.0 - a.0))
    }
    return last.1 + (t - last.0)
}

/// A hand-held camera's drift in points: a few slow waves added up, so it wanders without repeating.
func handheld(_ t: Double, _ amount: Double, seed: Double = 0) -> CGPoint {
    CGPoint(
        x: amount * (0.6 * sin(t * 1.3 + seed) + 0.3 * sin(t * 2.9 + seed * 2.1) + 0.1 * sin(t * 6.7 + seed * 3.3)),
        y: amount * (0.6 * sin(t * 1.1 + seed * 5.1) + 0.3 * sin(t * 3.4 + seed * 1.7) + 0.1 * sin(t * 5.9 + seed)))
}

// MARK: - The Dock

/// The Dock's glass in desktop.webp, in screen points. It runs off the left edge.
let dockFrame = CGRect(x: -40, y: ground, width: 346, height: 81)
let dockPath = CGPath(roundedRect: dockFrame, cornerWidth: 20, cornerHeight: 20, transform: nil)

// MARK: - Drawing a filmed frame

let filmSpace = CGColorSpace(name: CGColorSpace.sRGB)!
let filmContext = CIContext(options: [.workingColorSpace: filmSpace, .outputColorSpace: filmSpace])

/// A transparent frame-sized layer, drawn with y going down as the frame is.
func filmLayer(_ draw: (CGContext) -> Void) -> CIImage {
    let layer = CGContext(
        data: nil, width: videoWidth, height: videoHeight, bitsPerComponent: 8, bytesPerRow: videoWidth * 4,
        space: filmSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    layer.translateBy(x: 0, y: height)
    layer.scaleBy(x: 1, y: -1)
    draw(layer)
    return CIImage(cgImage: layer.makeImage()!)
}

/// Moves the context into the camera's view of the desktop, in screen points.
func applyCamera(_ view: (scale: Double, centre: CGPoint), ctx: CGContext) {
    ctx.translateBy(x: width / 2, y: height / 2)
    ctx.scaleBy(x: view.scale, y: view.scale)
    ctx.translateBy(x: -view.centre.x, y: -view.centre.y)
}

extension CIImage {
    func blurred(_ radius: Double) -> CIImage {
        guard radius > 0.2 else { return self }
        return clampedToExtent().applyingGaussianBlur(sigma: radius / 2).cropped(to: extent)
    }

    /// Smeared sideways, as a fast pan smears what is behind the subject.
    func streaked(_ radius: Double) -> CIImage {
        guard radius > 0.5 else { return self }
        return clampedToExtent().applyingFilter(
            "CIMotionBlur", parameters: [kCIInputRadiusKey: radius, kCIInputAngleKey: 0]
        ).cropped(to: extent)
    }
}

func graded(_ image: CIImage, _ grade: Grade) -> CIImage {
    let matrix = CIFilter.colorMatrix()
    matrix.inputImage = image
    matrix.rVector = CIVector(x: grade.gain.0, y: 0, z: 0, w: 0)
    matrix.gVector = CIVector(x: 0, y: grade.gain.1, z: 0, w: 0)
    matrix.bVector = CIVector(x: 0, y: 0, z: grade.gain.2, w: 0)
    matrix.biasVector = CIVector(x: grade.lift.0, y: grade.lift.1, z: grade.lift.2, w: 0)
    let controls = CIFilter.colorControls()
    controls.inputImage = matrix.outputImage
    controls.saturation = Float(grade.saturation)
    controls.contrast = Float(grade.contrast)
    let exposure = CIFilter.exposureAdjust()
    exposure.inputImage = controls.outputImage
    exposure.ev = Float(grade.exposure)
    return exposure.outputImage!.cropped(to: image.extent)
}

/// Film grain: grey noise, twice the size of a video pixel, laid over the frame in soft light.
func grained(_ image: CIImage, amount: Double, t: Double) -> CIImage {
    guard amount > 0 else { return image }
    let frame = Int((t * fps).rounded())
    let noise = CIFilter.randomGenerator().outputImage!
        .transformed(by: CGAffineTransform(translationX: 977 * hash(frame), y: 613 * hash(frame + 7_919)))
        .transformed(by: CGAffineTransform(scaleX: 2, y: 2))
        .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0])
        .applyingFilter(
            "CIColorMatrix",
            parameters: [
                "inputRVector": CIVector(x: amount, y: 0, z: 0, w: 0),
                "inputGVector": CIVector(x: 0, y: amount, z: 0, w: 0),
                "inputBVector": CIVector(x: 0, y: 0, z: amount, w: 0),
                "inputBiasVector": CIVector(x: 0.5 * (1 - amount), y: 0.5 * (1 - amount), z: 0.5 * (1 - amount), w: 0),
            ]
        )
        .cropped(to: image.extent)
    return noise.applyingFilter("CISoftLightBlendMode", parameters: [kCIInputBackgroundImageKey: image])
}

/// Draws a shot through its look into `ctx`, which `render` has set up with y going down.
func film(_ shot: Shot, look: Look, t: Double, desktop: CGImage, screen: CGSize, ctx: CGContext) {
    let view = cameraView(shot, t: t, screen: screen)
    let desktopSize = CGSize(
        width: Double(desktop.width) / pixelsPerPoint, height: Double(desktop.height) / pixelsPerPoint)

    // The wallpaper through a longer lens: magnified about the middle of the view, and shifted for parallax.
    var back = shot
    back.camera = Camera(
        x: view.centre.x + look.backgroundShift.x, zoom: shot.camera.zoom * look.backgroundZoom,
        below: shot.camera.below, middle: view.centre.y + look.backgroundShift.y)
    back.shake = 0
    let wallpaper = filmLayer { c in
        c.setFillColor(CGColor(gray: 0, alpha: 1))
        c.fill(CGRect(x: 0, y: 0, width: width, height: height))
        drawWorld(back, t: t, desktop: desktop, screen: screen, parts: [.desktop], ctx: c)
    }.blurred(look.backgroundBlur).streaked(look.backgroundStreak)

    let dock = filmLayer { c in
        applyCamera(view, ctx: c)
        c.addPath(dockPath)
        c.clip()
        c.interpolationQuality = .high
        drawImage(desktop, in: CGRect(origin: .zero, size: desktopSize), ctx: c)
        if look.reflection && !shot.catHidden {
            // Mirrored about the top edge of the Dock, faint, as glass reflects.
            c.setAlpha(0.16)
            c.translateBy(x: 0, y: 2 * ground)
            c.scaleBy(x: 1, y: -1)
            drawCat(coat: shot.coat, catX: shot.catX, pose: shot.pose, t: t, ctx: c)
        }
    }.blurred(look.dockBlur)

    var subject = shot
    if look.cursorBlur != nil { subject.cursor = nil }
    let cats = filmLayer { c in
        drawWorld(subject, t: t, desktop: desktop, screen: screen, parts: [.back, .cats, .front], ctx: c)
    }.blurred(look.subjectBlur)

    var frame = cats.composited(over: dock.composited(over: wallpaper))
    if let cursorBlur = look.cursorBlur, let cursor = shot.cursor {
        let pointer = filmLayer { c in
            applyCamera(view, ctx: c)
            drawCursor(at: cursor, press: shot.cursorPress, ctx: c)
        }.blurred(cursorBlur)
        frame = pointer.composited(over: frame)
    }
    if let foreground = look.foreground {
        frame = filmLayer(foreground).blurred(look.foregroundBlur).composited(over: frame)
    }

    frame = graded(frame, look.grade)
    if look.bloom > 0 {
        let bloom = CIFilter.bloom()
        bloom.inputImage = frame.clampedToExtent()
        bloom.radius = 24
        bloom.intensity = Float(look.bloom)
        frame = bloom.outputImage!.cropped(to: frame.extent)
    }
    frame = grained(frame, amount: look.grain, t: t)

    filmContext.render(
        frame, toBitmap: ctx.data!, rowBytes: videoWidth * 4,
        bounds: CGRect(x: 0, y: 0, width: videoWidth, height: videoHeight), format: .RGBA8, colorSpace: filmSpace)

    if let gameBoy = look.gameBoy {
        // Where the sprites are, so they get flat shades and the background gets the dither.
        var sprites = [UInt8](repeating: 0, count: videoWidth * videoHeight * 4)
        filmContext.render(
            cats, toBitmap: &sprites, rowBytes: videoWidth * 4,
            bounds: CGRect(x: 0, y: 0, width: videoWidth, height: videoHeight), format: .RGBA8, colorSpace: filmSpace)
        applyGameBoy(gameBoy, to: ctx, sprites: sprites)
    }

    let full = CGRect(x: 0, y: 0, width: width, height: height)
    let centre = CGPoint(x: width / 2, y: height / 2)
    ctx.drawRadialGradient(
        vignette, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: 1150 / max(0.5, look.vignette),
        options: [.drawsAfterEndLocation])
    if shot.flash > 0 {
        ctx.setFillColor(CGColor(gray: 1, alpha: shot.flash))
        ctx.fill(full)
    }
    for layer in shot.layers where layer.depth == .screen { layer.draw(in: shot, t: t, ctx: ctx) }
}

/// Turns the frame in `ctx`'s bitmap, whose first row is the top of the frame, into a Game Boy's screen. Each block
/// takes its average brightness. A block mostly covered by `sprites`, a frame of the cats layer, gets a flat green;
/// the background is dithered, a shade darker than the sprites, so they stand out.
func applyGameBoy(_ gameBoy: GameBoy, to ctx: CGContext, sprites: [UInt8]) {
    let pixels = ctx.data!.assumingMemoryBound(to: UInt8.self)
    let size = GameBoy.block
    let greens = GameBoy.greens
    let across = (videoWidth + size - 1) / size
    let down = (videoHeight + size - 1) / size
    // Each block's average brightness, and whether sprites cover most of it.
    var brightness = [Double](repeating: 0, count: across * down)
    var sprite = [Bool](repeating: false, count: across * down)
    for row in 0..<down {
        for column in 0..<across {
            let rows = row * size..<min(row * size + size, videoHeight)
            let columns = column * size..<min(column * size + size, videoWidth)
            var total = 0
            var cover = 0
            for y in rows {
                for x in columns {
                    let i = (y * videoWidth + x) * 4
                    total += 54 * Int(pixels[i]) + 183 * Int(pixels[i + 1]) + 19 * Int(pixels[i + 2])
                    cover += Int(sprites[i + 3])
                }
            }
            let count = rows.count * columns.count
            brightness[row * across + column] = Double(total) / Double(256 * 255 * count)
            sprite[row * across + column] = cover > 128 * count
        }
    }
    for row in 0..<down {
        for column in 0..<across {
            let rows = row * size..<min(row * size + size, videoHeight)
            let columns = column * size..<min(column * size + size, videoWidth)
            let distance = hypot(
                Double(column * size + size / 2) - gameBoy.centre.x, Double(row * size + size / 2) - gameBoy.centre.y)
            if gameBoy.clear > 0 && distance < gameBoy.clear { continue }
            var level = 3
            if gameBoy.clear <= 0 || distance >= gameBoy.clear + Double(2 * size) {
                if sprite[row * across + column] {
                    level = GameBoy.spriteSteps.filter { brightness[row * across + column] >= $0 }.count
                } else {
                    // The background's brightness smoothed over the blocks round it, so ripples do not speckle.
                    var sum = 0.0
                    var n = 0.0
                    for r in max(0, row - 2)...min(down - 1, row + 2) {
                        for c in max(0, column - 2)...min(across - 1, column + 2) where !sprite[r * across + c] {
                            sum += brightness[r * across + c]
                            n += 1
                        }
                    }
                    let v = clamp01(1.1 * sum / n - 0.12) * 3
                    let threshold = GameBoy.bayer[row % 4][column % 4]
                    level = min(3, Int(v) + (v - v.rounded(.down) > threshold ? 1 : 0))
                }
            }
            // The last row and column of each block are a shade darker, for the screen's grid.
            let colour = greens[level]
            let gap = greens[max(0, level - 1)]
            for y in rows {
                for x in columns {
                    let i = (y * videoWidth + x) * 4
                    let edge = y == rows.upperBound - 1 || x == columns.upperBound - 1
                    let c = edge && level > 0 ? mixRGB(colour, gap, 0.35) : colour
                    (pixels[i], pixels[i + 1], pixels[i + 2], pixels[i + 3]) = (c.0, c.1, c.2, 255)
                }
            }
        }
    }
}

func mixRGB(_ a: (UInt8, UInt8, UInt8), _ b: (UInt8, UInt8, UInt8), _ u: Double) -> (UInt8, UInt8, UInt8) {
    func m(_ x: UInt8, _ y: UInt8) -> UInt8 { UInt8(lerp(Double(x), Double(y), u).rounded()) }
    return (m(a.0, b.0), m(a.1, b.1), m(a.2, b.2))
}

// MARK: - Documentary text

/// A line of documentary text in Georgia. `*word*` is set in italic.
func georgiaLine(_ text: String, size: Double, colour: CGColor, italic: Bool = false) -> CTLine {
    let attributed = NSMutableAttributedString()
    for (i, part) in text.components(separatedBy: "*").enumerated() {
        let name = (i % 2 == 1) != italic ? "Georgia-Italic" : "Georgia"
        attributed.append(
            NSAttributedString(
                string: part,
                attributes: [
                    .font: NSFont(name: name, size: size)!,
                    NSAttributedString.Key(kCTForegroundColorAttributeName as String): colour,
                ]))
    }
    return CTLineCreateWithAttributedString(attributed)
}

/// Draws a line of text with its baseline's left end at `at`, in video pixels with y going down.
func drawLine(_ line: CTLine, at: CGPoint, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: at.x, y: at.y)
    ctx.scaleBy(x: 1, y: -1)
    ctx.textPosition = .zero
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

/// The narration as a subtitle, white Georgia high in the frame, clear of close-ups and inside the safe area. It
/// fades in over a few frames and out before `until`.
func drawSubtitle(_ text: String, from: Double, until: Double, t: Double, ctx: CGContext) {
    guard t >= from && t < until else { return }
    // A line up from frame 0 is there at full strength, for the cover.
    let alpha = min(from == 0 ? 1 : clamp01((t - from) / 0.12), clamp01((until - t) / 0.12))
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.setShadow(offset: CGSize(width: 0, height: 3), blur: 14, color: CGColor(gray: 0, alpha: 0.85))
    for (i, row) in text.split(separator: "\n").enumerated() {
        let line = georgiaLine(String(row), size: 58, colour: CGColor(gray: 1, alpha: 1))
        let lineWidth = CTLineGetTypographicBounds(line, nil, nil, nil)
        drawLine(line, at: CGPoint(x: width / 2 - lineWidth / 2, y: 380 + Double(i) * 70), ctx: ctx)
    }
    ctx.restoreGState()
}

/// A documentary's caption naming the animal: a rule that draws out, then the name in italic and a line of detail.
func drawLowerThird(_ name: String, _ detail: String, age: Double, until: Double, ctx: CGContext) {
    guard age >= 0 && age < until else { return }
    let out = clamp01((until - age) / 0.25)
    let left = 150.0
    let top = 1040.0
    ctx.saveGState()
    ctx.setAlpha(out)
    ctx.setShadow(offset: CGSize(width: 0, height: 2), blur: 10, color: CGColor(gray: 0, alpha: 0.7))
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.9))
    ctx.fill(CGRect(x: left, y: top, width: 420 * easeOut(clamp01(age / 0.5)), height: 3))
    let nameLine = georgiaLine(name, size: 64, colour: CGColor(gray: 1, alpha: 1), italic: true)
    let detailLine = georgiaLine(detail, size: 38, colour: CGColor(gray: 0.92, alpha: 1))
    ctx.setAlpha(out * clamp01((age - 0.2) / 0.3))
    drawLine(nameLine, at: CGPoint(x: left, y: top - 24), ctx: ctx)
    ctx.setAlpha(out * clamp01((age - 0.45) / 0.3))
    drawLine(detailLine, at: CGPoint(x: left, y: top + 58), ctx: ctx)
    ctx.restoreGState()
}
