// The morph video, made 2026-12-05: phone footage of the real app on a real Mac flattens into the rendered video
// of the same take, and tilts back into the footage before the loop.
//
// scripts/film.sh played the take, and a phone filmed it. The take's log, morph/take.jsonl, holds every tick:
// the cat's pose and window, and the cursor. The render replays the log, so it matches the footage to the frame.
// 2026-12-05-morph.sh cuts the footage into frames and runs morph/track.swift, which finds how the phone saw the
// screen in each one. The flatten moves the footage from the phone's view to straight on, and fades it into the
// render, drawn with the same warp.

import Foundation

#if PICTURE
import CoreGraphics
import ImageIO
#endif

/// Phone footage of the real app flattens into the rendered video of the same take, frame for frame, and tilts
/// back into the footage before the loop.
struct MorphVideo: Video {
    let name = "morph"
    #if PICTURE
    func scene(_ t: Double) -> Shot { morphScene(t) }
    var captions: [(Double, String)] { morphCaptions }
    var pixelCaptions: PixelCaptions? { morphPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.morph() }
    #endif
}

/// When things happen in the morph video.
enum MorphCue {
    /// The take's time at video time 0, when the first pounce is mid-leap.
    static let frameZero = 2.92
    /// The footage's time less the take's, found from the first leap.
    static let clipOffset = 1.49
    /// The footage flattens and fades into the render.
    static let flatten = 2.0
    static let flattened = 2.5
    /// A cut on the beat from the end of the take back to its start. The cat sits in the same spot at both.
    static let cut = 16.0
    /// The render tilts and fades back into the footage.
    static let tilt = 18.5
    static let tilted = 19.0
    /// Halfway through each fade, where the caption changes.
    static let swaps = [(flatten + flattened) / 2, (tilt + tilted) / 2]
    /// The first pounce lands, a quarter of a second into the video.
    static let landing = 0.25
    /// The paw hits the cursor.
    static let swats = [1.0, 2.5, 4.0, 5.5, 15.0]
    /// The cursor rests on her face and she kneads.
    static let knead = 7.8
    /// The second pounce: the crouch, the leap, mid-leap on the drop, and the landing.
    static let crouch = 13.1
    static let leap = 13.85
    static let secondLanding = 14.25
    /// The first pounce's crouch and leap, in the footage that leads into frame 0.
    static let firstCrouch = 19.1
    static let firstLeap = 19.85

    /// The take's time at a video time. After the cut the take starts again, and reaches frame 0 at the loop.
    static func takeTime(_ t: Double) -> Double { t < cut ? t + frameZero : t - duration + frameZero }
}

// MARK: - Picture

#if PICTURE

let morphCoat = Coat.calico

/// The video's part of the filming Mac's screen starts here, in screen points with y pointing down. The desktop
/// is laid out from it like desktop.webp: the Dock's top at `ground` and the cat's start at `home`.
let morphOrigin = CGPoint(x: 1043, y: 274)
/// The filming Mac's screen height, and the Dock's top in the log's coordinates, which have y pointing up.
let morphScreenHeight = 1117.0
let morphDockTop = 88.0
/// The render's camera, close to the footage's framing. The frame's bottom shows a strip of the bezel.
let morphCamera = Camera(x: 200, zoom: 1.5, feet: 1540, below: 30)
let morphBezel = CGColor(srgbRed: 0.08, green: 0.08, blue: 0.09, alpha: 1)

/// One tick of the take's log, laid out on the video's desktop.
struct MorphTick {
    let t: Double
    let pose: Pose
    let catX: Double
    let cursor: CGPoint
}

let morphTake: [MorphTick] = {
    let url = repo.appendingPathComponent("tools/video/morph/take.jsonl")
    let text = try! String(contentsOf: url, encoding: .utf8)
    return text.split(separator: "\n").map { line in
        let fields = try! JSONSerialization.jsonObject(with: Data(line.utf8)) as! [String: Any]
        let window = fields["window"] as! [Double]
        let cursor = fields["cursor"] as! [Double]
        var pose = Pose()
        pose.animation = (fields["animation"] as! String).replacingOccurrences(of: ".", with: "-")
        pose.frame = fields["frame"] as! Int
        pose.flipped = fields["flipped"] as! Bool
        if let eyes = fields["eyes"] as? [String: Any] {
            if let open = eyes["open"] as? [Int] {
                pose.eyes = .gaze(open[0], open[1])
            } else if let named = eyes["named"] as? String {
                pose.eyes = .named(named)
            }
        }
        pose.mouth = fields["mouth"] as? String
        pose.effects = fields["effects"] as! [String]
        pose.effectsRise = fields["effectsRise"] as! Int
        pose.offsetX = fields["offsetX"] as! Int
        // A window raised off the Dock lifts the cat as much.
        pose.lift = (fields["lift"] as! Double) + (window[1] - morphDockTop) / spritePixel
        return MorphTick(
            t: fields["t"] as! Double, pose: pose, catX: window[0] - morphOrigin.x,
            cursor: CGPoint(x: cursor[0] - morphOrigin.x, y: morphScreenHeight - cursor[1] - morphOrigin.y))
    }
}()

/// The tick on screen at a take time: the last one logged by then, or the first before the take starts.
func morphTick(at time: Double) -> MorphTick {
    var low = 0
    var high = morphTake.count - 1
    while low < high {
        let middle = (low + high + 1) / 2
        if morphTake[middle].t <= time { low = middle } else { high = middle - 1 }
    }
    return morphTake[low]
}

// MARK: Homographies

/// A 3 by 3 matrix, row by row, taking points to points in perspective.
typealias Homography = [Double]

func project(_ h: Homography, _ p: CGPoint) -> CGPoint {
    let w = h[6] * p.x + h[7] * p.y + h[8]
    return CGPoint(x: (h[0] * p.x + h[1] * p.y + h[2]) / w, y: (h[3] * p.x + h[4] * p.y + h[5]) / w)
}

func inverted(_ m: Homography) -> Homography {
    let (a, b, c, d, e, f, g, h, i) = (m[0], m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8])
    let det = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g)
    return [
        (e * i - f * h) / det, (c * h - b * i) / det, (b * f - c * e) / det,
        (f * g - d * i) / det, (a * i - c * g) / det, (c * d - a * f) / det,
        (d * h - e * g) / det, (b * g - a * h) / det, (a * e - b * d) / det,
    ]
}

/// `a` after `b`.
func compose(_ a: Homography, _ b: Homography) -> Homography {
    var product = Homography(repeating: 0, count: 9)
    for row in 0..<3 {
        for column in 0..<3 {
            for k in 0..<3 { product[row * 3 + column] += a[row * 3 + k] * b[k * 3 + column] }
        }
    }
    return product
}

/// The homography taking 4 points exactly to 4 others.
func homography(from: [CGPoint], to: [CGPoint]) -> Homography {
    var a: [[Double]] = []
    var b: [Double] = []
    for (p, q) in zip(from, to) {
        a.append([p.x, p.y, 1, 0, 0, 0, -q.x * p.x, -q.x * p.y])
        b.append(q.x)
        a.append([0, 0, 0, p.x, p.y, 1, -q.y * p.x, -q.y * p.y])
        b.append(q.y)
    }
    // Gaussian elimination with partial pivoting.
    for column in 0..<8 {
        let pivot = (column..<8).max { abs(a[$0][column]) < abs(a[$1][column]) }!
        a.swapAt(column, pivot)
        b.swapAt(column, pivot)
        for row in (column + 1)..<8 {
            let factor = a[row][column] / a[column][column]
            for k in column..<8 { a[row][k] -= factor * a[column][k] }
            b[row] -= factor * b[column]
        }
    }
    var x = [Double](repeating: 0, count: 8)
    for row in stride(from: 7, through: 0, by: -1) {
        x[row] = ((row + 1)..<8).reduce(b[row]) { $0 - a[row][$1] * x[$1] } / a[row][row]
    }
    return x + [1]
}

// MARK: Images as bytes

/// An RGBA image as bytes, top row first.
struct Pixels {
    let width: Int
    let height: Int
    var bytes: [UInt8]

    init(width: Int, height: Int) {
        self.width = width
        self.height = height
        bytes = [UInt8](repeating: 0, count: width * height * 4)
    }

    init(_ image: CGImage, width: Int? = nil, height: Int? = nil) {
        self.init(width: width ?? image.width, height: height ?? image.height)
        let (w, h) = (self.width, self.height)
        bytes.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            context.interpolationQuality = .high
            context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
    }

    var image: CGImage {
        let provider = CGDataProvider(data: Data(bytes) as CFData)!
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider,
            decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    }
}

/// A bilinear sample of an RGBA image in raw bytes, or false outside it.
@inline(__always)
func sample(
    _ source: UnsafePointer<UInt8>, width: Int, height: Int, _ p: CGPoint, into out: UnsafeMutablePointer<UInt8>
) -> Bool {
    guard p.x >= 0, p.y >= 0, p.x < Double(width - 1), p.y < Double(height - 1) else { return false }
    let x0 = Int(p.x)
    let y0 = Int(p.y)
    let fx = p.x - Double(x0)
    let fy = p.y - Double(y0)
    let i = (y0 * width + x0) * 4
    let down = width * 4
    for c in 0..<4 {
        let top = Double(source[i + c]) * (1 - fx) + Double(source[i + 4 + c]) * fx
        let bottom = Double(source[i + down + c]) * (1 - fx) + Double(source[i + down + 4 + c]) * fx
        out[c] = UInt8(top * (1 - fy) + bottom * fy + 0.5)
    }
    return true
}

/// A box blur of each channel, run twice, which is close to a Gaussian.
func blurred(_ image: Pixels, radius: Int) -> Pixels {
    var out = image
    for _ in 0..<2 {
        for (along, across) in [(image.width, image.height), (image.height, image.width)] {
            let horizontal = along == image.width
            let source = out.bytes
            for line in 0..<across {
                for c in 0..<4 {
                    func index(_ k: Int) -> Int {
                        (horizontal ? line * image.width + k : k * image.width + line) * 4 + c
                    }
                    var sum = 0
                    for k in 0...radius { sum += Int(source[index(min(k, along - 1))]) }
                    sum += radius * Int(source[index(0)])
                    for k in 0..<along {
                        out.bytes[index(k)] = UInt8(sum / (2 * radius + 1))
                        sum +=
                            Int(source[index(min(k + radius + 1, along - 1))]) - Int(source[index(max(k - radius, 0))])
                    }
                }
            }
        }
    }
    return out
}

// MARK: The desktop

/// The filming Mac's desktop behind the video's part of the screen, at 2 pixels a point: the screenshot of its
/// wallpaper, and the Dock from desktop.webp, whose icons sit in the same places, over a blur of the wallpaper.
let morphDesktop: CGImage = {
    let width = 1144
    let height = Int((morphScreenHeight - morphOrigin.y) * 2)
    let wallpaper = loadImage(stages!.appendingPathComponent("morph/desktop.png"))
    var drawn = Pixels(width: width, height: height)
    drawn.bytes.withUnsafeMutableBytes { buffer in
        let context = CGContext(
            data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.translateBy(x: 0, y: Double(height))
        context.scaleBy(x: 2, y: -2)
        context.interpolationQuality = .high
        let size = CGSize(width: Double(wallpaper.width) / 2, height: Double(wallpaper.height) / 2)
        drawImage(
            wallpaper, in: CGRect(origin: CGPoint(x: -morphOrigin.x, y: -morphOrigin.y), size: size), ctx: context)
    }

    // The Dock's glass is the wallpaper behind it, blurred and a little lighter, with a light rim.
    let old = Pixels(desktop)
    let glass = blurred(drawn, radius: 14)
    let dock = CGRect(x: -200, y: 1510, width: 812, height: 165)
    let radius = 42.0
    /// The parts of desktop.webp's Dock to keep: the icons, the divider, the Trash and the open-app dots.
    let kept: [CGRect] = [
        CGRect(x: 22, y: 1539, width: 105, height: 106), CGRect(x: 154, y: 1539, width: 105, height: 106),
        CGRect(x: 286, y: 1539, width: 105, height: 106), CGRect(x: 428, y: 1522, width: 16, height: 140),
        CGRect(x: 476, y: 1526, width: 110, height: 132), CGRect(x: 62, y: 1652, width: 24, height: 18),
        CGRect(x: 326, y: 1652, width: 24, height: 18),
    ]
    let glassColour = [141.0, 168, 143]
    for y in Int(dock.minY)..<min(Int(dock.maxY), old.height) {
        for x in 0..<Int(dock.maxX) {
            // How far inside the Dock's rounded shape this pixel is.
            let dx = max(dock.minX + radius - Double(x), Double(x) - (dock.maxX - radius), 0)
            let dy = max(dock.minY + radius - Double(y), Double(y) - (dock.maxY - radius), 0)
            let inside = radius - hypot(dx, dy)
            guard inside > -1 else { continue }
            let edge = clamp01(inside + 0.5)
            let rim = inside < 2.5 ? 0.28 : 0.06
            let i = (y * width + x) * 4
            let j = (y * old.width + x) * 4
            var keep = 0.0
            if kept.contains(where: { $0.contains(CGPoint(x: x, y: y)) }) {
                let distance = (0..<3).map { abs(Double(old.bytes[j + $0]) - glassColour[$0]) }.max()!
                keep = clamp01((distance - 16) / 20)
            }
            for c in 0..<3 {
                let frosted = lerp(Double(glass.bytes[i + c]), 255, rim)
                let pixel = lerp(frosted, Double(old.bytes[j + c]), keep)
                drawn.bytes[i + c] = UInt8(lerp(Double(drawn.bytes[i + c]), pixel, edge).rounded())
            }
        }
    }
    return drawn.image
}()

// MARK: The footage

/// The footage frames the video uses, their times in the clip, and how the phone saw the screen in each: a
/// homography from screen points to footage pixels. 2026-12-05-morph.sh makes them.
struct MorphFootage {
    let folder: URL
    let times: [Double]
    let views: [Homography]

    init(_ folder: URL) {
        self.folder = folder
        let lines = try! String(contentsOf: folder.appendingPathComponent("track.txt"), encoding: .utf8)
            .split(separator: "\n").map { $0.split(separator: " ") }
        times = lines.map { Double($0[0])! }
        views = lines.map { $0.dropFirst().map { Double($0)! } }
    }

    /// The frame shown at a time in the clip.
    func index(at time: Double) -> Int {
        times.indices.min { abs(times[$0] - time) < abs(times[$1] - time) }!
    }

    func frame(_ index: Int) -> Pixels {
        let url = folder.appendingPathComponent(String(format: "frames/%03d.jpg", index + 1))
        return Pixels(loadImage(url), width: videoWidth, height: videoHeight)
    }
}

let morphFootage = MorphFootage(stages!.appendingPathComponent("morph"))

/// The render's camera as a homography from screen points to video pixels, worked out as `render` does.
let morphRenderView: Homography = {
    let scale = width / screen.width * morphCamera.zoom
    let halfW = width / 2 / scale
    let halfH = height / 2 / scale
    let cx = min(max(morphCamera.x, halfW), screen.width - halfW)
    let cameraY = ground - (morphCamera.feet - height / 2) / scale
    let cy = min(max(cameraY, halfH), screen.height + morphCamera.below - halfH)
    return [
        scale, 0, (-morphOrigin.x - cx) * scale + width / 2, 0, scale, (-morphOrigin.y - cy) * scale + height / 2, 0,
        0, 1,
    ]
}()

/// 4 screen points round the part of the screen both the footage and the render show. The warp moves them.
let morphHandles = [
    CGPoint(x: 1080, y: 700), CGPoint(x: 1500, y: 700), CGPoint(x: 1500, y: 1100), CGPoint(x: 1080, y: 1100),
]

/// How far the footage has flattened: 0 as filmed, 1 straight on like the render.
func morphFlat(_ t: Double) -> Double? {
    if t < MorphCue.flatten || t >= MorphCue.tilted { return 0 }
    if t < MorphCue.flattened { return (t - MorphCue.flatten) / (MorphCue.flattened - MorphCue.flatten) }
    if t >= MorphCue.tilt { return 1 - (t - MorphCue.tilt) / (MorphCue.tilted - MorphCue.tilt) }
    return nil
}

/// Draws the footage over the render, which is already in the frame, warped as far as `morphFlat` says. Through
/// the warp the footage fades into the render, warped the same way, so the cat and the Dock stay put while the
/// phone's colours turn into the render's.
func drawMorphFootage(_ t: Double, ctx: CGContext) {
    guard let flat = morphFlat(t) else { return }
    let out = ctx.data!.assumingMemoryBound(to: UInt8.self)
    let count = videoWidth * videoHeight * 4
    let index = morphFootage.index(at: MorphCue.takeTime(t) + MorphCue.clipOffset)
    let frame = morphFootage.frame(index)
    if flat == 0 {
        frame.bytes.withUnsafeBufferPointer { out.update(from: $0.baseAddress!, count: count) }
        return
    }
    let render = Array(UnsafeBufferPointer(start: out, count: count))
    let footageView = morphFootage.views[index]
    let move = easeInOut(flat)
    let from = morphHandles.map { project(footageView, $0) }
    let to = zip(from, morphHandles.map { project(morphRenderView, $0) }).map { lerp($0, $1, move) }
    let warp = homography(from: from, to: to)
    let footageBack = inverted(warp)
    let renderBack = inverted(compose(warp, compose(footageView, inverted(morphRenderView))))
    let fade = clamp01((flat - 0.15) / 0.7)
    let renderShare = fade * fade * (3 - 2 * fade)
    let last = CGPoint(x: Double(videoWidth) - 1.001, y: Double(videoHeight) - 1.001)
    /// How far inside its image a point is, from 0 at the edge to 1 a feather's width in, so an image that does
    /// not fill the frame fades out at its edges.
    func reach(_ q: CGPoint) -> Double {
        clamp01(min(q.x, q.y, last.x - q.x, last.y - q.y) / 60)
    }
    func clamped(_ q: CGPoint) -> CGPoint { CGPoint(x: min(max(q.x, 0), last.x), y: min(max(q.y, 0), last.y)) }
    var seen = [UInt8](repeating: 0, count: 8)
    frame.bytes.withUnsafeBufferPointer { footage in
        render.withUnsafeBufferPointer { render in
            seen.withUnsafeMutableBufferPointer { seen in
                let (f, r) = (seen.baseAddress!, seen.baseAddress! + 4)
                for y in 0..<videoHeight {
                    for x in 0..<videoWidth {
                        let p = CGPoint(x: Double(x) + 0.5, y: Double(y) + 0.5)
                        let qf = project(footageBack, p)
                        let qr = project(renderBack, p)
                        _ = sample(footage.baseAddress!, width: videoWidth, height: videoHeight, clamped(qf), into: f)
                        _ = sample(render.baseAddress!, width: videoWidth, height: videoHeight, clamped(qr), into: r)
                        // Where only one of them reaches, it shows. Where neither does, the stretched edge of the
                        // one with the larger share shows.
                        var wf = (1 - renderShare) * reach(qf)
                        var wr = renderShare * reach(qr)
                        if wf + wr < 1e-6 { (wf, wr) = renderShare < 0.5 ? (1, 0) : (0, 1) }
                        let o = out + (y * videoWidth + x) * 4
                        for c in 0..<3 { o[c] = UInt8((Double(f[c]) * wf + Double(r[c]) * wr) / (wf + wr) + 0.5) }
                        o[3] = 255
                    }
                }
            }
        }
    }
}

// MARK: The scene

func morphScene(_ t: Double) -> Shot {
    let tick = morphTick(at: MorphCue.takeTime(t))
    var shot = Shot()
    shot.coat = morphCoat
    shot.catX = tick.catX
    shot.pose = tick.pose
    shot.cursor = tick.cursor
    shot.camera = morphCamera
    shot.draw(.desktop) { ctx in
        let screenBottom = morphScreenHeight - morphOrigin.y
        drawImage(morphDesktop, in: CGRect(x: 0, y: 0, width: 572, height: screenBottom), ctx: ctx)
        ctx.setFillColor(morphBezel)
        ctx.fill(CGRect(x: -100, y: screenBottom, width: 800, height: 100))
    }
    shot.draw(.screen) { ctx in drawMorphFootage(t, ctx: ctx) }
    return shot
}

let morphCaptions: [(Double, String)] = [
    (0.0, "my *actual* Mac\n~filmed on my phone"),
    (MorphCue.swaps[0], "the *video* version"),
    (6.0, "*same* take\n~frame for frame"),
    (Music.drop, "*not* AI\n~a real Mac app"),
    (MorphCue.swaps[1], "want one on\n*your* Mac?"),
]

let morphPixelCaptions = PixelCaptions(
    morphCaptions,
    hits: [(0, true), (MorphCue.swaps[0], true), (Music.drop, true), (MorphCue.swaps[1], true)]
        + MorphCue.swats.map { ($0, false) },
    impacts: [Music.drop], style: .box)

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// The morph video's sound effects.
    func morph() {
        thud(MorphCue.landing, gain: 0.5)
        // A little softer than usual: at full strength the swat on 5.5 clips once encoded.
        for at in MorphCue.swats { swipe(at, gain: 0.8) }
        // A soft rush through each fade.
        for at in MorphCue.swaps { whoosh(at - 0.25, length: 0.5, gain: 0.25) }
        purr(MorphCue.knead)
        purr(MorphCue.knead + 0.8)
        pounce(wiggle: MorphCue.crouch, leap: MorphCue.leap, landing: MorphCue.secondLanding)
        // The first pounce, in the footage before the loop. The leap's rush ends at the loop.
        for i in 0..<6 { tick(MorphCue.firstCrouch + Double(i) * 0.12, gain: 0.12) }
        whoosh(MorphCue.firstLeap - 0.15, length: 0.3, gain: 0.45)
    }
}

#endif
