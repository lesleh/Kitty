// Finds the keyboard in a frame by reading its key labels.
//
// Vision reads the labels. Each label it knows has a place on the keyboard, in key units, so every read gives a
// pair of points. A random-sample fit keeps the pairs that agree, which throws out misreads. The keyboard is then
// drawn straight on, and read again, which finds labels too slanted or small to read in the frame itself.

import CoreGraphics
import Foundation
import Vision

/// Where each label sits, in key units, on a MacBook keyboard. Letters are in the middle of their keys. The number
/// row has its digit in the lower half and its symbol in the upper half. The function row's "F5" text is in the
/// lower half of its short keys. Letters and numbers are the same on the UK and US layouts. A label on 2 keys,
/// such as one read as either the letter O or the digit 0, has both places.
let labelPlaces: [String: [(Double, Double)]] = {
    var places: [String: [(Double, Double)]] = [:]
    func add(_ label: String, _ u: Double, _ v: Double) { places[label, default: []].append((u, v)) }
    for n in 1...12 { add("F\(n)", Double(n) + 1, 0.11) }
    for (i, digit) in "1234567890".enumerated() { add(String(digit), Double(i) + 1.5, 1.12) }
    for (i, symbol) in "!@£$%^&*()".enumerated() { add(String(symbol), Double(i) + 1.5, 0.78) }
    for (row, (start, letters)) in [(2.0, "QWERTYUIOP"), (2.25, "ASDFGHJKL"), (2.75, "ZXCVBNM")].enumerated() {
        for (i, letter) in letters.enumerated() { add(String(letter), start + Double(i), Double(row) + 2) }
    }
    return places
}()

/// A label Vision read, and where its middle is in the image it read.
struct Read {
    let label: String
    let x: Double
    let y: Double
}

/// Every word Vision reads in an image, split at spaces, with its middle in pixels (y down).
func readLabels(_ image: CGImage) -> [Read] {
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = false
    request.minimumTextHeight = 0.004
    try? VNImageRequestHandler(cgImage: image).perform([request])
    let w = Double(image.width)
    let h = Double(image.height)
    var reads: [Read] = []
    for observation in request.results ?? [] {
        guard let text = observation.topCandidates(1).first else { continue }
        let string = text.string
        var start = string.startIndex
        while start < string.endIndex {
            guard !string[start].isWhitespace else {
                start = string.index(after: start)
                continue
            }
            var end = start
            while end < string.endIndex && !string[end].isWhitespace { end = string.index(after: end) }
            let word = String(string[start..<end]).uppercased()
            if labelPlaces[word] != nil, let box = try? text.boundingBox(for: start..<end)?.boundingBox {
                reads.append(Read(label: word, x: box.midX * w, y: (1 - box.midY) * h))
            }
            start = end
        }
    }
    return reads
}

/// Reads the whole frame, then each quarter of it at twice the size, so labels too small to read whole are found.
/// Reads of the same label in about the same place are kept once.
func readFrame(_ frame: Picture) -> [Read] {
    var reads = readLabels(frame.cgImage)
    let w = frame.width
    let h = frame.height
    let tw = w * 5 / 8
    let th = h * 5 / 8
    for (x0, y0) in [(0, 0), (w - tw, 0), (0, h - th), (w - tw, h - th)] {
        guard let tile = frame.cgImage.cropping(to: CGRect(x: x0, y: y0, width: tw, height: th)),
            let context = CGContext(
                data: nil, width: tw * 2, height: th * 2, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { continue }
        context.interpolationQuality = .high
        context.draw(tile, in: CGRect(x: 0, y: 0, width: tw * 2, height: th * 2))
        guard let big = context.makeImage() else { continue }
        for read in readLabels(big) {
            let x = Double(x0) + read.x / 2
            let y = Double(y0) + read.y / 2
            if !reads.contains(where: { $0.label == read.label && hypot($0.x - x, $0.y - y) < 8 }) {
                reads.append(Read(label: read.label, x: x, y: y))
            }
        }
    }
    return reads
}

/// A pair of points: a read's place on the keyboard and in the frame.
struct Match {
    let read: Int
    let label: String
    let keys: (Double, Double)
    let frame: (Double, Double)
}

/// Pairs every read with every place its label has.
func matches(_ reads: [Read], placedBy toFrame: (Read) -> (Double, Double) = { ($0.x, $0.y) }) -> [Match] {
    reads.enumerated().flatMap { i, read in
        labelPlaces[read.label]!.map { Match(read: i, label: read.label, keys: $0, frame: toFrame(read)) }
    }
}

/// How far a match is from a homography, in keys: its miss in pixels over the size of a key there.
func miss(_ h: Matrix, _ m: Match) -> Double {
    let p = apply(h, m.keys)
    let q = apply(h, (m.keys.0 + 1, m.keys.1))
    return hypot(p.0 - m.frame.0, p.1 - m.frame.1) / max(hypot(q.0 - p.0, q.1 - p.1), 1e-9)
}

/// Whether a homography could be a keyboard seen from the typing side: the whole keyboard in front of the camera,
/// not mirrored, and its keys between 4 and 2000 pixels wide.
func plausible(_ h: Matrix) -> Bool {
    let corners = [(0.0, -0.5), (15.0, -0.5), (15.0, 5.0), (0.0, 5.0)]
    let ws = corners.map { h[6] * $0.0 + h[7] * $0.1 + h[8] }
    guard ws.allSatisfy({ $0 > 0 }) || ws.allSatisfy({ $0 < 0 }) else { return false }
    for (u, v) in corners {
        let p = apply(h, (u, v))
        let a = apply(h, (u + 1, v))
        let b = apply(h, (u, v + 1))
        let ax = (a.0 - p.0, a.1 - p.1)
        let bx = (b.0 - p.0, b.1 - p.1)
        // u to the right of the frame and v down it, give or take a turn of the camera: no mirror image.
        guard ax.0 * bx.1 - ax.1 * bx.0 > 0 else { return false }
        let size = hypot(ax.0, ax.1)
        guard size > 4, size < 2000 else { return false }
    }
    return true
}

/// The homography that the most reads agree with, fitted to all of them, and the matches it keeps.
func robustFit(_ all: [Match], within: Double = 0.2, tries: Int = 4000) -> (Matrix, [Match])? {
    let reads = Set(all.map(\.read))
    guard reads.count >= 4 else { return nil }
    var seed: UInt64 = 0x9E37_79B9_7F4A_7C15
    func random(_ n: Int) -> Int {
        seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((seed >> 33) % UInt64(n))
    }
    func area(_ a: (Double, Double), _ b: (Double, Double), _ c: (Double, Double)) -> Double {
        abs((b.0 - a.0) * (c.1 - a.1) - (c.0 - a.0) * (b.1 - a.1)) / 2
    }
    func kept(_ h: Matrix) -> [Match] {
        guard plausible(h) else { return [] }
        // The best place for each read, if it is close enough, and the best read for each key.
        var best: [Int: (Double, Match)] = [:]
        for m in all {
            let d = miss(h, m)
            if d < within, d < (best[m.read]?.0 ?? .infinity) { best[m.read] = (d, m) }
        }
        var perKey: [String: (Double, Match)] = [:]
        for (d, m) in best.values {
            let key = "\(m.keys.0),\(m.keys.1)"
            if d < (perKey[key]?.0 ?? .infinity) { perKey[key] = (d, m) }
        }
        let found = perKey.values.map(\.1)
        // Reads along one row cannot fix the keyboard's tilt.
        let us = found.map(\.keys.0)
        let vs = found.map(\.keys.1)
        guard let u0 = us.min(), let u1 = us.max(), let v0 = vs.min(), let v1 = vs.max(), u1 - u0 >= 4, v1 - v0 >= 0.9
        else { return [] }
        return found
    }
    var bestKept: [Match] = []
    for _ in 0..<tries {
        var sample: [Match] = []
        while sample.count < 4 {
            let m = all[random(all.count)]
            if !sample.contains(where: { $0.read == m.read || $0.keys == m.keys }) { sample.append(m) }
        }
        let k = sample.map(\.keys)
        guard
            [area(k[0], k[1], k[2]), area(k[0], k[1], k[3]), area(k[0], k[2], k[3]), area(k[1], k[2], k[3])]
                .allSatisfy({ $0 > 0.4 })
        else { continue }
        let h = homography(k, sample.map(\.frame))
        let found = kept(h)
        if found.count > bestKept.count { bestKept = found }
    }
    guard bestKept.count >= 5 else { return nil }
    // Refit to everything kept, then keep again with the better fit.
    var h = homography(bestKept.map(\.keys), bestKept.map(\.frame))
    for _ in 0..<2 {
        let again = kept(h)
        guard again.count >= 5 else { break }
        bestKept = again
        h = homography(bestKept.map(\.keys), bestKept.map(\.frame))
    }
    return (h, bestKept)
}

/// The keyboard seen straight on, `scale` pixels to a key, from u = -0.5 and v = -0.6.
let straightOrigin = (-0.5, -0.6)
let straightSize = (15.5, 5.6)

func straighten(_ frame: Picture, _ h: Matrix, scale: Double) -> Picture {
    let w = Int(straightSize.0 * scale)
    let ht = Int(straightSize.1 * scale)
    var out = Picture(width: w, height: ht, channels: 3)
    for y in 0..<ht {
        for x in 0..<w {
            let keys = (straightOrigin.0 + (Double(x) + 0.5) / scale, straightOrigin.1 + (Double(y) + 0.5) / scale)
            let p = apply(h, keys)
            if let c = frame.sample(p.0, p.1) {
                let i = out.index(x, y)
                out.data[i] = c[0]
                out.data[i + 1] = c[1]
                out.data[i + 2] = c[2]
            }
        }
    }
    return out
}

struct Calibration {
    /// Key units to frame pixels.
    let homography: Matrix
    let kept: [Match]
    let seen: [Match]
}

/// Finds the keyboard in a frame, from its labels, or from `given` labels and pixels if there are any.
func calibrate(_ frame: Picture, given: [Read] = []) -> Calibration? {
    var all = given.isEmpty ? matches(readFrame(frame)) : matches(given)
    guard var (h, kept) = robustFit(all) else { return nil }
    if given.isEmpty {
        // Read again, straight on, at 2 sizes, so small and slanted labels are found too.
        for scale in [90.0, 140.0] {
            let straight = straighten(frame, h, scale: scale)
            let reads = readLabels(straight.cgImage)
            let more = matches(reads) { read in
                apply(h, (straightOrigin.0 + read.x / scale, straightOrigin.1 + read.y / scale))
            }
            let offset = (all.map(\.read).max() ?? 0) + 1
            all += more.map { Match(read: $0.read + offset, label: $0.label, keys: $0.keys, frame: $0.frame) }
            guard let better = robustFit(all) else { break }
            (h, kept) = better
        }
    }
    return Calibration(homography: h, kept: kept, seen: all)
}

/// The frame with the fitted keys drawn on, kept reads in green and the rest in red, to check a calibration.
func drawCheck(_ frame: Picture, _ calibration: Calibration, pose: Pose? = nil, tilt: Double = 19) -> CGImage {
    let image = frame.cgImage
    let w = image.width
    let ht = image.height
    let context = CGContext(
        data: nil, width: w, height: ht, bitsPerComponent: 8, bytesPerRow: w * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: ht))
    context.translateBy(x: 0, y: CGFloat(ht))
    context.scaleBy(x: 1, y: -1)
    let h = calibration.homography
    func line(_ a: (Double, Double), _ b: (Double, Double)) {
        let p = apply(h, a)
        let q = apply(h, b)
        context.move(to: CGPoint(x: p.0, y: p.1))
        context.addLine(to: CGPoint(x: q.0, y: q.1))
    }
    context.setLineWidth(2)
    context.setStrokeColor(red: 0.2, green: 1, blue: 0.3, alpha: 0.7)
    for v in stride(from: 0.5, through: 4.5, by: 1) { line((0.5, v), (14.5, v)) }
    for row in 1...4 {
        let start = [1.0, 1.5, 1.75, 2.25][row - 1]
        for k in 0...12 {
            let u = start + Double(k)
            line((u, Double(row) - 0.5), (u, Double(row) + 0.5))
        }
    }
    context.strokePath()
    if let pose {
        // Upright posts, 2 keys tall, in yellow.
        context.setStrokeColor(red: 1, green: 0.9, blue: 0.1, alpha: 0.9)
        for u in [2.0, 7.0, 12.0] {
            let a = pose.project(u, 3)
            let b = pose.project(u, 3, 2)
            context.move(to: CGPoint(x: a.0, y: a.1))
            context.addLine(to: CGPoint(x: b.0, y: b.1))
        }
        context.strokePath()
        // Where the screen's light is read, in cyan.
        let band = screenBand(pose: pose, tilt: tilt)
        context.setStrokeColor(red: 0.2, green: 0.9, blue: 1, alpha: 0.9)
        context.move(to: CGPoint(x: band[0].0, y: band[0].1))
        for p in band.dropFirst() + [band[0]] { context.addLine(to: CGPoint(x: p.0, y: p.1)) }
        context.strokePath()
    }
    let keptReads = Set(calibration.kept.map(\.read))
    for (read, matches) in Dictionary(grouping: calibration.seen, by: \.read) {
        let m = matches[0]
        let good = keptReads.contains(read)
        context.setFillColor(red: good ? 0.2 : 1, green: good ? 1 : 0.2, blue: 0.2, alpha: 0.9)
        context.fillEllipse(in: CGRect(x: m.frame.0 - 5, y: m.frame.1 - 5, width: 10, height: 10))
    }
    return context.makeImage()!
}
