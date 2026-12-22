// Images as floats from 0 to 1: frames in RGB, sprites in RGBA with straight (not premultiplied) alpha.

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct Picture {
    let width: Int
    let height: Int
    /// Channels per pixel: 3 for a frame, 4 for a sprite.
    let channels: Int
    var data: [Float]

    init(width: Int, height: Int, channels: Int, fill: Float = 0) {
        self.width = width
        self.height = height
        self.channels = channels
        data = [Float](repeating: fill, count: width * height * channels)
    }

    init(width: Int, height: Int, channels: Int, data: [Float]) {
        self.width = width
        self.height = height
        self.channels = channels
        self.data = data
    }

    /// Reads raw 8-bit RGB or RGBA, as ffmpeg writes with `-pix_fmt rgb24` or `rgba`.
    init(raw: Data, width: Int, height: Int, channels: Int) {
        self.init(width: width, height: height, channels: channels, data: raw.map { Float($0) / 255 })
    }

    init(cgImage image: CGImage, channels: Int) {
        let w = image.width
        let h = image.height
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        let context = CGContext(
            data: &bytes, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        var out = Picture(width: w, height: h, channels: channels)
        for i in 0..<(w * h) {
            let a = Float(bytes[i * 4 + 3]) / 255
            for c in 0..<3 {
                let premultiplied = Float(bytes[i * 4 + c]) / 255
                out.data[i * channels + c] = channels == 4 ? (a > 0 ? premultiplied / a : 0) : premultiplied
            }
            if channels == 4 { out.data[i * 4 + 3] = a }
        }
        self = out
    }

    static func load(_ path: String, channels: Int) -> Picture? {
        guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
            let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { return nil }
        return Picture(cgImage: image, channels: channels)
    }

    /// The 35 mm equivalent focal length in a photo's EXIF, if it has one.
    static func focal35(_ path: String) -> Double? {
        guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any],
            let mm = exif[kCGImagePropertyExifFocalLenIn35mmFilm] as? Double, mm > 0
        else { return nil }
        return mm
    }

    func index(_ x: Int, _ y: Int) -> Int { (y * width + x) * channels }

    /// Bilinear, or nil outside the image.
    func sample(_ x: Double, _ y: Double) -> [Float]? {
        guard x >= 0, y >= 0, x <= Double(width - 1), y <= Double(height - 1) else { return nil }
        let x0 = min(Int(x), width - 2)
        let y0 = min(Int(y), height - 2)
        let fx = Float(x - Double(x0))
        let fy = Float(y - Double(y0))
        var out = [Float](repeating: 0, count: channels)
        let i = index(x0, y0)
        let j = index(x0, y0 + 1)
        for c in 0..<channels {
            let top = data[i + c] * (1 - fx) + data[i + channels + c] * fx
            let bottom = data[j + c] * (1 - fx) + data[j + channels + c] * fx
            out[c] = top * (1 - fy) + bottom * fy
        }
        return out
    }

    /// Bilinear in the first channel, or nil outside the image. Allocates nothing, for the tracker's inner loop.
    @inline(__always) func value(_ x: Double, _ y: Double) -> Float? {
        guard x >= 0, y >= 0, x <= Double(width - 1), y <= Double(height - 1) else { return nil }
        let x0 = min(Int(x), width - 2)
        let y0 = min(Int(y), height - 2)
        let fx = Float(x - Double(x0))
        let fy = Float(y - Double(y0))
        let i = (y0 * width + x0) * channels
        let j = i + width * channels
        let top = data[i] * (1 - fx) + data[i + channels] * fx
        let bottom = data[j] * (1 - fx) + data[j + channels] * fx
        return top * (1 - fy) + bottom * fy
    }

    /// Bilinear in an RGBA picture, or nil outside it. Allocates nothing, for drawing.
    @inline(__always) func rgba(_ x: Double, _ y: Double) -> SIMD4<Float>? {
        guard x >= 0, y >= 0, x <= Double(width - 1), y <= Double(height - 1) else { return nil }
        let x0 = min(Int(x), width - 2)
        let y0 = min(Int(y), height - 2)
        let fx = Float(x - Double(x0))
        let fy = Float(y - Double(y0))
        let i = (y0 * width + x0) * 4
        let j = i + width * 4
        func at(_ k: Int) -> SIMD4<Float> { SIMD4(data[k], data[k + 1], data[k + 2], data[k + 3]) }
        let top = at(i) * (1 - fx) + at(i + 4) * fx
        let bottom = at(j) * (1 - fx) + at(j + 4) * fx
        return top * (1 - fy) + bottom * fy
    }

    /// Brightness, 0 to 1, of an RGB frame.
    func luma(_ x: Int, _ y: Int) -> Float {
        let i = index(x, y)
        return 0.2126 * data[i] + 0.7152 * data[i + 1] + 0.0722 * data[i + 2]
    }

    var gray: Picture {
        var out = Picture(width: width, height: height, channels: 1)
        for y in 0..<height {
            for x in 0..<width { out.data[y * width + x] = luma(x, y) }
        }
        return out
    }

    /// A box blur, `radius` pixels each way, in every channel.
    func blurred(_ radius: Int) -> Picture {
        guard radius > 0 else { return self }
        var out = self
        let c = channels
        var line = [Float](repeating: 0, count: max(width, height) * c)
        for y in 0..<height {
            for x in 0..<width { for k in 0..<c { line[x * c + k] = data[index(x, y) + k] } }
            for k in 0..<c {
                var sum: Float = 0
                for x in 0..<min(radius, width) { sum += line[x * c + k] }
                for x in 0..<width {
                    if x + radius < width { sum += line[(x + radius) * c + k] }
                    if x - radius - 1 >= 0 { sum -= line[(x - radius - 1) * c + k] }
                    out.data[index(x, y) + k] = sum / Float(min(width - 1, x + radius) - max(0, x - radius) + 1)
                }
            }
        }
        let rows = out.data
        for x in 0..<width {
            for y in 0..<height { for k in 0..<c { line[y * c + k] = rows[index(x, y) + k] } }
            for k in 0..<c {
                var sum: Float = 0
                for y in 0..<min(radius, height) { sum += line[y * c + k] }
                for y in 0..<height {
                    if y + radius < height { sum += line[(y + radius) * c + k] }
                    if y - radius - 1 >= 0 { sum -= line[(y - radius - 1) * c + k] }
                    out.data[index(x, y) + k] = sum / Float(min(height - 1, y + radius) - max(0, y - radius) + 1)
                }
            }
        }
        return out
    }

    /// 3 box blurs, close to a Gaussian of about `sigma` pixels.
    func gaussian(_ sigma: Double) -> Picture {
        let r = Int((sigma * sigma / 3 * 4 + 1).squareRoot() / 2 + 0.5)
        return blurred(r).blurred(r).blurred(r)
    }

    /// A true Gaussian blur, for the small blurs where box blurs are too coarse.
    func smoothed(_ sigma: Double) -> Picture {
        guard sigma > 0.05 else { return self }
        let r = Int(ceil(sigma * 3))
        let kernel = (-r...r).map { Float(exp(-Double($0 * $0) / (2 * sigma * sigma))) }
        let total = kernel.reduce(0, +)
        let weights = kernel.map { $0 / total }
        let c = channels
        var across = self
        for y in 0..<height {
            for x in 0..<width {
                for k in 0..<c {
                    var sum: Float = 0
                    for (i, w) in weights.enumerated() {
                        sum += w * data[index(min(width - 1, max(0, x + i - r)), y) + k]
                    }
                    across.data[index(x, y) + k] = sum
                }
            }
        }
        var out = across
        for y in 0..<height {
            for x in 0..<width {
                for k in 0..<c {
                    var sum: Float = 0
                    for (i, w) in weights.enumerated() {
                        sum += w * across.data[index(x, min(height - 1, max(0, y + i - r))) + k]
                    }
                    out.data[index(x, y) + k] = sum
                }
            }
        }
        return out
    }

    func cropped(_ x0: Int, _ y0: Int, _ w: Int, _ h: Int) -> Picture {
        var out = Picture(width: w, height: h, channels: channels)
        for y in 0..<h {
            for x in 0..<w {
                for k in 0..<channels { out.data[out.index(x, y) + k] = data[index(x0 + x, y0 + y) + k] }
            }
        }
        return out
    }

    /// How blurred a grey picture is, as a Gaussian's sigma in pixels: from the width of its strongest edges, such
    /// as the printed edges of key labels, which are sharp on the keys themselves. The median over many edges, from
    /// where each rises past 10% to where it passes 90%, which is 2.56 sigma for a blurred step.
    var edgeBlur: Double? {
        var edges: [(x: Int, y: Int, gx: Double, gy: Double, m: Double)] = []
        for y in 1..<(height - 1) {
            for x in 1..<(width - 1) {
                let gx = Double(data[index(x + 1, y)] - data[index(x - 1, y)]) / 2
                let gy = Double(data[index(x, y + 1)] - data[index(x, y - 1)]) / 2
                edges.append((x, y, gx, gy, hypot(gx, gy)))
            }
        }
        guard edges.count > 1000 else { return nil }
        edges.sort { $0.m > $1.m }
        var widths: [Double] = []
        for e in edges.prefix(max(50, edges.count / 200)) {
            let dx = e.gx / e.m
            let dy = e.gy / e.m
            func at(_ t: Double) -> Float? { value(Double(e.x) + dx * t, Double(e.y) + dy * t) }
            let ts = stride(from: -8.0, through: 8, by: 0.25).map { $0 }
            guard ts.allSatisfy({ at($0) != nil }) else { continue }
            let low = ts.filter { $0 <= 0 }.map { at($0)! }.min()!
            let high = ts.filter { $0 >= 0 }.map { at($0)! }.max()!
            guard high - low > 0.1 else { continue }
            let l10 = low + 0.1 * (high - low)
            let l90 = low + 0.9 * (high - low)
            guard let t10 = ts.filter({ $0 <= 0 }).reversed().first(where: { at($0)! <= l10 }),
                let t90 = ts.filter({ $0 >= 0 }).first(where: { at($0)! >= l90 })
            else { continue }
            widths.append(t90 - t10)
        }
        guard widths.count >= 20 else { return nil }
        widths.sort()
        return widths[widths.count / 2] / 2.563
    }

    /// 8-bit bytes, RGB or RGBA as stored.
    var bytes: Data {
        Data(data.map { UInt8(max(0, min(255, ($0 * 255).rounded()))) })
    }

    var cgImage: CGImage {
        let w = width
        let h = height
        var rgba = [UInt8](repeating: 255, count: w * h * 4)
        for i in 0..<(w * h) {
            let a = channels == 4 ? data[i * 4 + 3] : 1
            for c in 0..<3 {
                rgba[i * 4 + c] = UInt8(max(0, min(255, (data[i * channels + c] * a * 255).rounded())))
            }
            rgba[i * 4 + 3] = UInt8(max(0, min(255, (a * 255).rounded())))
        }
        let provider = CGDataProvider(data: Data(rgba) as CFData)!
        return CGImage(
            width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }

    /// Writes a PNG, or a JPEG when the path ends in .jpg or .jpeg.
    func save(_ path: String) {
        let jpeg = path.lowercased().hasSuffix(".jpg") || path.lowercased().hasSuffix(".jpeg")
        let type = (jpeg ? UTType.jpeg : UTType.png).identifier as CFString
        let url = URL(fileURLWithPath: path)
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let destination = CGImageDestinationCreateWithURL(url as CFURL, type, 1, nil)!
        let options = [kCGImageDestinationLossyCompressionQuality: 0.92] as CFDictionary
        CGImageDestinationAddImage(destination, cgImage, jpeg ? options : nil)
        CGImageDestinationFinalize(destination)
    }
}
