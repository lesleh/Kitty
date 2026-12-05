// Finds how the phone saw the screen in each frame of the morph video's footage: a homography from screen points,
// y pointing down, to footage pixels.
//
//   track <repo> <reference.gray> <times.txt> < frames.gray > track.txt
//
// Grey images are one byte a pixel. reference.gray is the footage's frame at `referenceTime`, frames.gray the
// frames to track and times.txt their times in the clip, one a line. The footage is 1080x1920.
//
// Each line out is a frame's time and the 9 numbers of its homography, row by row.
//
// The reference frame is fitted to things whose screen positions are known exactly: the cat, from the take's log;
// the cursor's tip; the Dock's icons; and the bottom edge of the screen. Each other frame is fitted to the
// reference frame, with the cat and the cursor left out, so the phone's shake is followed to a fraction of a pixel.

import CoreGraphics
import Foundation
import ImageIO

let footageWidth = 1080
let footageHeight = 1920
let screenHeight = 1117.0
/// Clip time less the take's time, found from the first pounce's leap.
let clipOffset = 1.49
let referenceTime = 3.45

/// Measured in the reference frame: the cursor's tip; the middles of the Xcode, Music and Messages icons, found
/// by their colours; and 4 points on the bottom edge of the screen, right of the Dock, found by the drop to the
/// dark bezel.
let cursorSeen = (183.5, 781.0)
let iconsSeen: [(screenX: Double, seen: (Double, Double))] = [
    (1080, (99.5, 1044)), (1146, (235.5, 1035)), (1212, (367, 1027)),
]
let edgeSeen: [(Double, Double)] = [(660, 1093), (780, 1084), (900, 1075), (1020, 1066)]

// MARK: - Homographies

typealias Matrix = [Double]

func apply(_ h: Matrix, _ p: (Double, Double)) -> (Double, Double) {
    let w = h[6] * p.0 + h[7] * p.1 + h[8]
    return ((h[0] * p.0 + h[1] * p.1 + h[2]) / w, (h[3] * p.0 + h[4] * p.1 + h[5]) / w)
}

func inverse(_ m: Matrix) -> Matrix {
    let (a, b, c, d, e, f, g, h, i) = (m[0], m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8])
    let det = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g)
    return [
        (e * i - f * h) / det, (c * h - b * i) / det, (b * f - c * e) / det,
        (f * g - d * i) / det, (a * i - c * g) / det, (c * d - a * f) / det,
        (d * h - e * g) / det, (b * g - a * h) / det, (a * e - b * d) / det,
    ]
}

/// Solves a x = b by Gaussian elimination with partial pivoting.
func solve(_ a: [[Double]], _ b: [Double]) -> [Double] {
    var a = a
    var b = b
    let n = b.count
    for column in 0..<n {
        let pivot = (column..<n).max { abs(a[$0][column]) < abs(a[$1][column]) }!
        a.swapAt(column, pivot)
        b.swapAt(column, pivot)
        for row in (column + 1)..<n {
            let factor = a[row][column] / a[column][column]
            for k in column..<n { a[row][k] -= factor * a[column][k] }
            b[row] -= factor * b[column]
        }
    }
    var x = [Double](repeating: 0, count: n)
    for row in stride(from: n - 1, through: 0, by: -1) {
        var sum = b[row]
        for k in (row + 1)..<n { sum -= a[row][k] * x[k] }
        x[row] = sum / a[row][row]
    }
    return x
}

/// The homography taking 4 points exactly to 4 others.
func homography(_ from: [(Double, Double)], _ to: [(Double, Double)]) -> Matrix {
    var rows: [[Double]] = []
    var values: [Double] = []
    for ((x, y), (u, v)) in zip(from, to) {
        rows.append([x, y, 1, 0, 0, 0, -u * x, -u * y])
        values.append(u)
        rows.append([0, 0, 0, x, y, 1, -v * x, -v * y])
        values.append(v)
    }
    return solve(rows, values) + [1]
}

/// The affine map that best takes each `from` point to its `to` point, as a homography.
func affine(_ from: [(Double, Double)], _ to: [(Double, Double)]) -> Matrix {
    var ata = [[Double]](repeating: [Double](repeating: 0, count: 6), count: 6)
    var atb = [Double](repeating: 0, count: 6)
    for ((x, y), (u, v)) in zip(from, to) {
        for (row, value) in [([x, y, 1, 0, 0, 0], u), ([0, 0, 0, x, y, 1], v)] {
            for i in 0..<6 {
                atb[i] += row[i] * value
                for j in 0..<6 { ata[i][j] += row[i] * row[j] }
            }
        }
    }
    return solve(ata, atb) + [0, 0, 1]
}

/// 4 screen points round the part of the screen the phone sees. A homography is moved by moving where they land.
let handles: [(Double, Double)] = [(1080, 700), (1500, 700), (1500, 1100), (1080, 1100)]

/// Improves a homography by nudging where the handles land, and any extra numbers, a step at a time, halving the
/// step when no nudge lowers the cost.
func minimise(
    _ h: Matrix, extras: [Double] = [], steps: [Double], cost: (Matrix, [Double]) -> Double
) -> (Matrix, [Double]) {
    var targets = handles.map { apply(h, $0) }
    var extras = extras
    var current = h
    var best = cost(h, extras)
    for step in steps {
        var improved = true
        while improved {
            improved = false
            for i in 0..<(8 + extras.count) {
                for sign in [-1.0, 1.0] {
                    var trial = targets
                    var trialExtras = extras
                    if i < 8 {
                        if i % 2 == 0 { trial[i / 2].0 += sign * step } else { trial[i / 2].1 += sign * step }
                    } else {
                        trialExtras[i - 8] += sign * step / 2
                    }
                    let candidate = homography(handles, trial)
                    let c = cost(candidate, trialExtras)
                    if c < best {
                        best = c
                        targets = trial
                        extras = trialExtras
                        current = candidate
                        improved = true
                    }
                }
            }
        }
    }
    return (current, extras)
}

// MARK: - Images

struct Gray {
    let width: Int
    let height: Int
    var pixels: [Float]

    init(width: Int, height: Int, pixels: [Float]) {
        self.width = width
        self.height = height
        self.pixels = pixels
    }

    init(_ data: Data, width: Int, height: Int) {
        self.init(width: width, height: height, pixels: data.map { Float($0) })
    }

    /// Bilinear, or nil outside the image.
    func sample(_ p: (Double, Double)) -> Float? {
        let (x, y) = p
        guard x >= 0, y >= 0, x < Double(width - 1), y < Double(height - 1) else { return nil }
        let x0 = Int(x)
        let y0 = Int(y)
        let fx = Float(x - Double(x0))
        let fy = Float(y - Double(y0))
        let i = y0 * width + x0
        let top = pixels[i] * (1 - fx) + pixels[i + 1] * fx
        let bottom = pixels[i + width] * (1 - fx) + pixels[i + width + 1] * fx
        return top * (1 - fy) + bottom * fy
    }

    /// A box blur, `radius` pixels each way, to soften the footage's moire.
    func blurred(_ radius: Int) -> Gray {
        var out = self
        for y in 0..<height {
            var sum: Float = 0
            for x in 0..<min(radius, width) { sum += pixels[y * width + x] }
            for x in 0..<width {
                if x + radius < width { sum += pixels[y * width + x + radius] }
                if x - radius - 1 >= 0 { sum -= pixels[y * width + x - radius - 1] }
                out.pixels[y * width + x] = sum / Float(min(width - 1, x + radius) - max(0, x - radius) + 1)
            }
        }
        let rows = out.pixels
        for x in 0..<width {
            var sum: Float = 0
            for y in 0..<min(radius, height) { sum += rows[y * width + x] }
            for y in 0..<height {
                if y + radius < height { sum += rows[(y + radius) * width + x] }
                if y - radius - 1 >= 0 { sum -= rows[(y - radius - 1) * width + x] }
                out.pixels[y * width + x] = sum / Float(min(height - 1, y + radius) - max(0, y - radius) + 1)
            }
        }
        return out
    }
}

/// Correlation of two lists of values, from -1 to 1.
func correlation(_ a: [Float], _ b: [Float]) -> Double {
    let n = Double(a.count)
    guard n > 50 else { return -1 }
    var sa = 0.0
    var sb = 0.0
    var saa = 0.0
    var sbb = 0.0
    var sab = 0.0
    for (x, y) in zip(a, b) {
        let (x, y) = (Double(x), Double(y))
        sa += x
        sb += y
        saa += x * x
        sbb += y * y
        sab += x * y
    }
    let cov = sab - sa * sb / n
    return cov / max((saa - sa * sa / n) * (sbb - sb * sb / n), 1e-9).squareRoot()
}

/// The cat's sitting sprite as grey values, without its eyes, which the app draws on top and which change.
func sitSprite(repo: String) -> [(column: Int, row: Int, value: Float)] {
    let folder = URL(fileURLWithPath: repo).appendingPathComponent(
        "Kitty/Assets.xcassets/Cat/cat-calico-sit-0.imageset")
    let file = try! FileManager.default.contentsOfDirectory(atPath: folder.path).first { $0.hasSuffix(".png") }!
    let source = CGImageSourceCreateWithURL(folder.appendingPathComponent(file) as CFURL, nil)!
    let image = CGImageSourceCreateImageAtIndex(source, 0, nil)!
    var rgba = [UInt8](repeating: 0, count: 32 * 32 * 4)
    let context = CGContext(
        data: &rgba, width: 32, height: 32, bitsPerComponent: 8, bytesPerRow: 128,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.draw(image, in: CGRect(x: 0, y: 0, width: 32, height: 32))
    var pixels: [(Int, Int, Float)] = []
    for row in 0..<32 {
        for column in 0..<32 {
            let k = (row * 32 + column) * 4
            guard rgba[k + 3] > 128, !((9...15).contains(row) && (8...23).contains(column)) else { continue }
            pixels.append(
                (column, row, 0.299 * Float(rgba[k]) + 0.587 * Float(rgba[k + 1]) + 0.114 * Float(rgba[k + 2])))
        }
    }
    return pixels
}

// MARK: - The take

/// Where the cat's window and the cursor were at a take time, in screen points with y pointing down.
struct Moment {
    let window: (x: Double, y: Double, width: Double, height: Double)
    let cursor: (Double, Double)

    /// Whether a screen point is under the cat's window or the cursor, with a margin.
    func covers(_ p: (Double, Double)) -> Bool {
        if p.0 > window.x - 8, p.0 < window.x + window.width + 8, p.1 > window.y - 8, p.1 < window.y + window.height {
            return true
        }
        return p.0 > cursor.0 - 8 && p.0 < cursor.0 + 26 && p.1 > cursor.1 - 8 && p.1 < cursor.1 + 30
    }
}

func readTake(_ path: String) -> [(t: Double, moment: Moment)] {
    let text = try! String(contentsOfFile: path, encoding: .utf8)
    return text.split(separator: "\n").map { line in
        let fields = try! JSONSerialization.jsonObject(with: Data(line.utf8)) as! [String: Any]
        let window = fields["window"] as! [Double]
        let cursor = fields["cursor"] as! [Double]
        return (
            fields["t"] as! Double,
            Moment(
                window: (window[0], screenHeight - window[1] - window[3], window[2], window[3]),
                cursor: (cursor[0], screenHeight - cursor[1]))
        )
    }
}

// MARK: - Main

let arguments = CommandLine.arguments
guard arguments.count == 4 else {
    FileHandle.standardError.write(Data("usage: track <repo> <reference.gray> <times.txt> < frames.gray\n".utf8))
    exit(2)
}
let repo = arguments[1]
let take = readTake(repo + "/tools/video/morph/take.jsonl")
func moment(atClip time: Double) -> Moment { (take.last { $0.t <= time - clipOffset } ?? take[0]).moment }

let reference = Gray(
    try! Data(contentsOf: URL(fileURLWithPath: arguments[2])), width: footageWidth, height: footageHeight
)
.blurred(1)
let referenceMoment = moment(atClip: referenceTime)
let cat = sitSprite(repo: repo)

// The reference frame: the cat sprite's match, plus how far the cursor, the icons and the edge land from where
// they were seen, in pixels. The icons' height on the screen is found along with the rest.
func referenceCost(_ h: Matrix, _ extras: [Double]) -> Double {
    let w = referenceMoment.window
    let frameTop = w.y + w.height - 128
    var sprite: [Float] = []
    var seen: [Float] = []
    for (column, row, value) in cat {
        guard let f = reference.sample(apply(h, (w.x + Double(4 * column) + 2, frameTop + Double(4 * row) + 2)))
        else { return 9 }
        sprite.append(value)
        seen.append(f)
    }
    var misses: [Double] = []
    let cursor = apply(h, referenceMoment.cursor)
    misses.append(hypot(cursor.0 - cursorSeen.0, cursor.1 - cursorSeen.1))
    for icon in iconsSeen {
        let p = apply(h, (icon.screenX, extras[0]))
        misses.append(hypot(p.0 - icon.seen.0, p.1 - icon.seen.1))
    }
    let back = inverse(h)
    for point in edgeSeen { misses.append((apply(back, point).1 - screenHeight) * 2) }
    return -correlation(sprite, seen) + misses.map { $0 * $0 }.reduce(0, +) / Double(misses.count) / 200
}

let firstGuess = affine(
    [referenceMoment.cursor] + iconsSeen.map { ($0.screenX, 1071) },
    [cursorSeen] + iconsSeen.map(\.seen))
let (referenceH, _) = minimise(
    firstGuess, extras: [1071], steps: [16, 8, 4, 2, 1, 0.5, 0.25], cost: referenceCost)

FileHandle.standardError.write(Data(String(format: "reference fit %.4f\n", referenceCost(referenceH, [1071])).utf8))

// Every frame, fitted to the reference frame over the screen, Dock included, with the cat and cursor left out of
// both.
let trackPoints: [(Double, Double)] = stride(from: 1040.0, through: 1640, by: 3).flatMap { x in
    stride(from: 560.0, through: 1112, by: 3).map { (x, $0) }
}
let times = try! String(contentsOfFile: arguments[3], encoding: .utf8).split(separator: "\n").compactMap {
    Double($0.trimmingCharacters(in: .whitespaces))
}
let referenceValues = trackPoints.map { reference.sample(apply(referenceH, $0)) }
var h = referenceH
let frameSize = footageWidth * footageHeight
for time in times {
    let data = FileHandle.standardInput.readData(ofLength: frameSize)
    guard data.count == frameSize else { break }
    let frame = Gray(data, width: footageWidth, height: footageHeight).blurred(1)
    let now = moment(atClip: time)
    let used = trackPoints.indices.filter {
        referenceValues[$0] != nil && !referenceMoment.covers(trackPoints[$0]) && !now.covers(trackPoints[$0])
    }
    let (found, _) = minimise(h, steps: [4, 2, 1, 0.5, 0.25, 0.125]) { candidate, _ in
        var a: [Float] = []
        var b: [Float] = []
        for i in used {
            guard let f = frame.sample(apply(candidate, trackPoints[i])) else { continue }
            a.append(f)
            b.append(referenceValues[i]!)
        }
        return -correlation(a, b)
    }
    h = found
    print(String(format: "%.4f", time), h.map { String(format: "%.9g", $0) }.joined(separator: " "))
}
