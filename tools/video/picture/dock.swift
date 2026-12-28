// A Dock drawn from scratch, with the Mac's default apps, for videos that need more icons than the screenshot's
// Dock has. It covers the screenshot's own Dock with water, so a video draws it at the `.desktop` depth before
// anything else. The icons come from stages/dock-icons.swift, which the video's script runs.

import CoreGraphics
import CoreImage
import Foundation

enum MacDock {
    /// The apps, left to right. The Trash sits after them, past the divider.
    static let apps = [
        "finder", "apps", "safari", "messages", "mail", "maps", "photos", "facetime", "calendar", "notes", "music",
        "settings",
    ]
    /// Apps with a running dot under them.
    static let running: Set<String> = ["finder", "safari", "messages", "music"]

    static let icon = 30.0
    static let pitch = 33.0
    static let padding = 6.0
    static let divider = 9.0
    static let top = ground
    static let height = 46.0
    static let bottom = top + height
    static let iconTop = top + 8
    static let corner = 15.0
    /// The middle of the 9:16 frame, where the Dock is centred, as macOS centres it on the screen.
    static let centre = 236.8
    /// The screen's bottom edge, where the display's bezel starts.
    static let screenBottom = 842.0

    /// Where the Dock's ends are, and each icon's centre, with each app's slot `weights` wide: 1 for a slot that
    /// is there, 0 for one that has closed. Apps not in `weights` are there.
    static func layout(_ weights: [String: Double]) -> (left: Double, right: Double, centres: [String: Double]) {
        let slots = apps.reduce(0.0) { $0 + (weights[$1] ?? 1) }
        let w = 2 * padding + (slots + 1) * pitch + divider
        let left = centre - w / 2
        var x = left + padding
        var centres: [String: Double] = [:]
        for app in apps {
            let weight = weights[app] ?? 1
            centres[app] = x + weight * pitch / 2
            x += weight * pitch
        }
        centres["divider"] = x + divider / 2
        x += divider
        centres["trash"] = x + pitch / 2
        return (left, left + w, centres)
    }

    /// An icon's square, centred on `x`, `lift` points up and `scale` times its size.
    static func iconRect(_ x: Double, lift: Double = 0, scale: Double = 1) -> CGRect {
        let size = icon * scale
        return CGRect(x: x - size / 2, y: iconTop + icon - size - lift, width: size, height: size)
    }

    /// The water strip from just above the screenshot's Dock, mirrored down over it, so it matches what is around it.
    static let water: CGImage? = desktop.cropping(
        to: CGRect(
            x: 0, y: (top - (screenBottom - top)) * pixelsPerPoint, width: Double(desktop.width),
            height: (screenBottom - top) * pixelsPerPoint))

    /// The same water, blurred, for the Dock's frosted glass.
    static let frost: CGImage? = {
        guard let water else { return nil }
        let blurred = CIImage(cgImage: water).clampedToExtent().applyingGaussianBlur(sigma: 18).cropped(
            to: CGRect(x: 0, y: 0, width: water.width, height: water.height))
        return CIContext().createCGImage(blurred, from: blurred.extent)
    }()

    /// Covers the screenshot's Dock and draws the bezel under the screen.
    static func drawGround(ctx: CGContext) {
        let width = Double(desktop.width) / pixelsPerPoint
        // Drawn above the Dock, then flipped about its top edge, so it lands over the Dock.
        let strip = CGRect(x: 0, y: top - (screenBottom - top), width: width, height: screenBottom - top)
        if let water {
            ctx.saveGState()
            ctx.translateBy(x: 0, y: 2 * top)
            ctx.scaleBy(x: 1, y: -1)
            drawImage(water, in: strip, ctx: ctx)
            ctx.restoreGState()
        }
        ctx.setFillColor(CGColor(gray: 0.07, alpha: 1))
        ctx.fill(CGRect(x: 0, y: screenBottom, width: width, height: 400))
        ctx.setFillColor(CGColor(gray: 0.22, alpha: 1))
        ctx.fill(CGRect(x: 0, y: screenBottom, width: width, height: 1))
    }

    /// The Dock, with each app's slot `weights` wide. Apps in `hidden` leave their slot empty, for an icon a video
    /// draws itself. `lift` raises an icon, for its bounce as it comes back, and `tilt` rocks it, in radians.
    static func draw(
        weights: [String: Double] = [:], hidden: Set<String> = [], lift: [String: Double] = [:],
        tilt: [String: Double] = [:], ctx: CGContext
    ) {
        let (left, right, centres) = layout(weights)
        let bar = CGRect(x: left, y: top, width: right - left, height: height)
        let shape = CGPath(roundedRect: bar, cornerWidth: corner, cornerHeight: corner, transform: nil)
        ctx.saveGState()
        ctx.interpolationQuality = .high
        ctx.saveGState()
        ctx.addPath(shape)
        ctx.clip()
        if let frost {
            ctx.translateBy(x: 0, y: 2 * top)
            ctx.scaleBy(x: 1, y: -1)
            drawImage(
                frost,
                in: CGRect(
                    x: 0, y: top - (screenBottom - top), width: Double(frost.width) / pixelsPerPoint,
                    height: screenBottom - top),
                ctx: ctx)
        }
        ctx.restoreGState()
        ctx.addPath(shape)
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.28))
        ctx.fillPath()
        ctx.addPath(
            CGPath(
                roundedRect: bar.insetBy(dx: 0.5, dy: 0.5), cornerWidth: corner, cornerHeight: corner,
                transform: nil))
        ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.5))
        ctx.setLineWidth(1)
        ctx.strokePath()
        ctx.addPath(shape)
        ctx.setStrokeColor(CGColor(gray: 0, alpha: 0.12))
        ctx.setLineWidth(0.5)
        ctx.strokePath()
        // The divider before the Trash.
        if let x = centres["divider"] {
            ctx.setFillColor(CGColor(gray: 0, alpha: 0.18))
            ctx.fill(CGRect(x: x - 0.5, y: top + 9, width: 1, height: height - 18))
        }
        for name in apps + ["trash"] where !hidden.contains(name) {
            guard let x = centres[name], name == "trash" || (weights[name] ?? 1) > 0 else { continue }
            let rect = iconRect(x, lift: lift[name] ?? 0)
            ctx.saveGState()
            ctx.translateBy(x: rect.midX, y: rect.maxY)
            ctx.rotate(by: tilt[name] ?? 0)
            drawImage(sprite("dock-\(name)"), in: rect.offsetBy(dx: -rect.midX, dy: -rect.maxY), ctx: ctx)
            ctx.restoreGState()
            if running.contains(name) && (weights[name] ?? 1) >= 1 {
                ctx.setFillColor(CGColor(gray: 0.1, alpha: 0.75))
                ctx.fillEllipse(in: CGRect(x: x - 1.5, y: bottom - 5, width: 3, height: 3))
            }
        }
        ctx.restoreGState()
    }
}

/// An icon cut out of the screenshot's own Dock, so it can hop, squash or tip. Plain Dock is drawn over its place, so
/// draw it at the `.desktop` depth. For a Dock with more apps, or one that closes up, use `MacDock`.
struct ScreenshotIcon {
    /// Where the icon is on the desktop, in points.
    let place: CGRect
    /// Whether to draw the running app's dot again, which the plain Dock covers.
    var running = true
    /// The icon's own outline, measured from the corner of `place`, so no Dock round it moves with it.
    var outline: CGPath? = nil
    private let image: CGImage?

    static let music = ScreenshotIcon(place: CGRect(x: 78, y: 771, width: 50, height: 50), running: false)
    static let messages = ScreenshotIcon(place: CGRect(x: 144, y: 771, width: 50, height: 50))
    /// All 4 icons, left to right, cut to their outlines: Xcode, Music, Messages and the Trash.
    static let all = [
        ScreenshotIcon(place: CGRect(x: 11, y: 770, width: 52, height: 52), outline: tile),
        ScreenshotIcon(place: CGRect(x: 77, y: 770, width: 52, height: 52), running: false, outline: tile),
        ScreenshotIcon(place: CGRect(x: 143, y: 770, width: 52, height: 52), outline: tile),
        ScreenshotIcon(place: CGRect(x: 239, y: 767, width: 52, height: 57), running: false, outline: bin),
    ]
    private static let tile = CGPath(
        roundedRect: CGRect(x: 1, y: 1, width: 50, height: 50), cornerWidth: 11, cornerHeight: 11, transform: nil)
    /// The Trash, wider at the top.
    private static let bin: CGPath = {
        let path = CGMutablePath()
        path.addLines(
            between: [(2, 6), (10, 1), (46, 1), (49, 6), (44, 53), (9, 53)].map { CGPoint(x: $0.0, y: $0.1) })
        path.closeSubpath()
        return path
    }()

    private static let top = 754.0
    private static let height = 83.5
    /// Plain Dock, from the gap between Messages and the divider.
    private static let plain = cut(CGRect(x: 198, y: top, width: 4, height: height))

    private static func cut(_ r: CGRect) -> CGImage? {
        desktop.cropping(
            to: CGRect(
                x: r.minX * pixelsPerPoint, y: r.minY * pixelsPerPoint, width: r.width * pixelsPerPoint,
                height: r.height * pixelsPerPoint))
    }

    init(place: CGRect, running: Bool = true, outline: CGPath? = nil) {
        self.place = place
        self.running = running
        self.outline = outline
        image = Self.cut(place)
    }

    /// Draws the icon `lift` points up. `squash` makes it wider and shorter, about its bottom edge, or taller when it
    /// is negative. `tilt` tips it, in radians.
    func draw(lift: Double = 0, squash: Double = 0, tilt: Double = 0, ctx: CGContext) {
        guard let image, let plain = Self.plain else { return }
        ctx.saveGState()
        ctx.interpolationQuality = .high
        drawImage(
            plain, in: CGRect(x: place.minX - 4, y: Self.top, width: place.width + 8, height: Self.height), ctx: ctx)
        ctx.translateBy(x: place.midX, y: place.maxY - lift)
        ctx.rotate(by: tilt)
        ctx.scaleBy(x: 1 + squash, y: 1 - squash)
        if let outline {
            var corner = CGAffineTransform(translationX: -place.width / 2, y: -place.height)
            ctx.addPath(outline.copy(using: &corner)!)
            ctx.clip()
        }
        drawImage(
            image, in: CGRect(x: -place.width / 2, y: -place.height, width: place.width, height: place.height), ctx: ctx
        )
        ctx.restoreGState()
        guard running else { return }
        ctx.setFillColor(CGColor(gray: 0.08, alpha: 0.9))
        ctx.fillEllipse(in: CGRect(x: place.midX - 1.6, y: 829.15, width: 3.2, height: 3.2))
    }

    /// The lift of an app that wants attention, `since` seconds after it starts: 3 hops in a second.
    static func attention(_ since: Double) -> Double {
        since >= 0 && since < 1 ? 16 * abs(sin(.pi * since * 3)) : 0
    }

    /// The lift of an icon knocked into the air, `since` seconds after: up to `height` points, then a small second hop.
    static func jolt(_ since: Double, height: Double = 27) -> Double {
        func hop(_ u: Double) -> Double { u > 0 && u < 1 ? 4 * u * (1 - u) : 0 }
        return height * (hop(since / 0.34) + 0.26 * hop((since - 0.34) / 0.18))
    }

    /// The squash of an icon that something bursts out of, `since` seconds after: it springs up, then settles. A
    /// negative `size` is a gulp, for something diving in.
    static func spring(_ since: Double, size: Double = 0.22) -> Double {
        since >= 0 ? -size * exp(-since * 9) * cos(since * 28) : 0
    }
}
