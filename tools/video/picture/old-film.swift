// A worn silent film: sepia, grain, flicker, dirt and a weave, on a strip across the frame. `shot.oldFilm` does all
// of it, and picture/title-card.swift draws the cards.

import CoreGraphics
import Foundation

enum OldFilm {
    /// Specks, a hair now and then and a pair of faint scratches, over a frame of `size`, new for each of 24 frames a
    /// second. Light enough that pixel art stays clear.
    static func dirt(_ t: Double, size: CGSize, ctx: CGContext) {
        let frame = Int(t * 24)
        func random(_ n: Int) -> Double { hash(frame * 31 + n) }
        for i in 0..<9 {
            let dark = i % 3 != 0
            ctx.setFillColor(CGColor(gray: dark ? 0.05 : 1, alpha: 0.8))
            let d = 2 + 2.5 * random(i + 100)
            ctx.fillEllipse(in: CGRect(x: random(i) * size.width, y: random(i + 50) * size.height, width: d, height: d))
        }
        // Each scratch wanders, and is there about half the time.
        for i in 0..<2 where hash(Int(t * 1.5) + i * 77) > 0.5 {
            let x = (hash(Int(t * 1.5) + i * 13) * 0.9 + 0.05) * size.width + 3 * random(i + 200)
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.2))
            ctx.fill(CGRect(x: x, y: 0, width: 1.5, height: size.height))
        }
        // The hair stays for 2 frames.
        let hair = frame / 2
        if hash(hair * 7) > 0.86 {
            let start = CGPoint(x: hash(hair + 1) * 900 + 60, y: hash(hair + 2) * 600 + 60)
            ctx.setStrokeColor(CGColor(gray: 0.05, alpha: 0.75))
            ctx.setLineWidth(2)
            ctx.move(to: start)
            ctx.addCurve(
                to: CGPoint(x: start.x + 30, y: start.y + 75), control1: CGPoint(x: start.x + 25, y: start.y + 10),
                control2: CGPoint(x: start.x + 75, y: start.y + 50))
            ctx.strokePath()
        }
    }

    /// Turns a strip sepia in place, with grain, a flicker and darker corners. The strip is RGBA, 8 bits each.
    static func sepia(_ strip: CGContext, t: Double) {
        let w = strip.width
        let h = strip.height
        let pixels = strip.data!.bindMemory(to: UInt8.self, capacity: strip.bytesPerRow * h)
        // The tint of each brightness: near black, then brown, then cream.
        let stops: [(Double, [Double])] = [
            (0, [16, 8, 4]), (0.25, [66, 36, 16]), (0.55, [168, 114, 64]), (0.8, [232, 194, 142]),
            (1, [255, 246, 226]),
        ]
        var tint = [UInt8](repeating: 0, count: 256 * 3)
        for level in 0..<256 {
            let u = Double(level) / 255
            let i = min(stops.count - 2, stops.lastIndex { $0.0 <= u } ?? 0)
            let v = (u - stops[i].0) / (stops[i + 1].0 - stops[i].0)
            for c in 0..<3 { tint[level * 3 + c] = UInt8(lerp(stops[i].1[c], stops[i + 1].1[c], v)) }
        }
        let frame = Int(t * 24)
        let flicker = Float(1 + 0.05 * (hash(frame + 900) - 0.5))
        var state = UInt32(truncatingIfNeeded: frame &* 2_654_435_761) | 1
        for y in 0..<h {
            let fy = (Float(y) / Float(h) - 0.5) * 2
            let row = y * strip.bytesPerRow
            for x in 0..<w {
                let fx = (Float(x) / Float(w) - 0.5) * 2
                let i = row + x * 4
                state ^= state << 13
                state ^= state >> 17
                state ^= state << 5
                let grain = Float(state & 0xff) / 255 * 20 - 10
                let light = 0.36 * Float(pixels[i]) + 0.52 * Float(pixels[i + 1]) + 0.12 * Float(pixels[i + 2])
                let corner = 1 - 0.13 * (fx * fx + fy * fy)
                let level = Int(max(0, min(255, light * flicker * corner + grain))) * 3
                pixels[i] = tint[level]
                pixels[i + 1] = tint[level + 1]
                pixels[i + 2] = tint[level + 2]
            }
        }
    }

    /// The strip each frame is drawn on, kept between frames.
    private static var strip: CGContext?

    static func strip(_ size: CGSize) -> CGContext {
        if let strip, strip.width == Int(size.width), strip.height == Int(size.height) { return strip }
        let made = CGContext(
            data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
            bytesPerRow: Int(size.width) * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        strip = made
        return made
    }
}

extension Shot {
    /// Fills the frame with an old film: `picture` drawn in colour on a strip of `size`, then worn and turned sepia, on
    /// black with its top at `top`. The strip's y goes down. It covers the desktop and hides the main cat. `still`
    /// stops the weave, for a title card.
    mutating func oldFilm(
        _ t: Double, size: CGSize = CGSize(width: 1080, height: 810), top: Double = 555, still: Bool = false,
        picture: @escaping (CGContext) -> Void
    ) {
        catHidden = true
        draw(.screen) { ctx in
            let strip = OldFilm.strip(size)
            strip.saveGState()
            strip.setFillColor(CGColor(gray: 0, alpha: 1))
            strip.fill(CGRect(origin: .zero, size: size))
            strip.translateBy(x: 0, y: size.height)
            strip.scaleBy(x: 1, y: -1)
            strip.saveGState()
            if !still { strip.translateBy(x: 1.6 * sin(t * 5.3), y: 1.4 * (hash(Int(t * 24) + 300) - 0.5)) }
            picture(strip)
            strip.restoreGState()
            OldFilm.dirt(t, size: size, ctx: strip)
            strip.restoreGState()
            OldFilm.sepia(strip, t: t)
            ctx.setFillColor(CGColor(gray: 0, alpha: 1))
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
            drawImage(strip.makeImage()!, in: CGRect(x: 0, y: top, width: size.width, height: size.height), ctx: ctx)
        }
    }
}
