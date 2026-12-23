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
