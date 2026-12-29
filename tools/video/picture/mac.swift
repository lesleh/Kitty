// Parts of macOS drawn from scratch: system text, a window, and the dialog an app asks permission with.

import AppKit
import CoreGraphics
import CoreText

/// A colour from its hex number, such as 0x0A7AFF.
func hexColour(_ hex: Int, alpha: Double = 1) -> CGColor {
    CGColor(
        srgbRed: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255,
        alpha: alpha)
}

/// A line of text in the system font.
struct SystemText {
    let line: CTLine
    let width: Double

    init(_ text: String, size: Double, weight: NSFont.Weight = .regular, colour: CGColor) {
        let attributed = NSAttributedString(
            string: text,
            attributes: [
                .font: NSFont.systemFont(ofSize: size, weight: weight),
                NSAttributedString.Key(kCTForegroundColorAttributeName as String): colour,
            ])
        line = CTLineCreateWithAttributedString(attributed)
        width = CTLineGetTypographicBounds(line, nil, nil, nil)
    }

    /// Draws the text with the left end of its baseline at `point`.
    func draw(at point: CGPoint, ctx: CGContext) {
        ctx.saveGState()
        ctx.translateBy(x: point.x, y: point.y)
        ctx.scaleBy(x: 1, y: -1)
        ctx.textPosition = .zero
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }
}

/// A small macOS window: its shadow, its frame, the 3 buttons and its title. A video draws what is in it.
struct MacWindow {
    let frame: CGRect
    let title: String
    /// The height of the title bar.
    static let bar = 17.0
    /// The width of the frame round the other 3 sides.
    static let edge = 5.0

    /// The part inside the frame, for the window's contents.
    var inside: CGRect {
        CGRect(
            x: frame.minX + Self.edge, y: frame.minY + Self.bar, width: frame.width - 2 * Self.edge,
            height: frame.height - Self.bar - Self.edge)
    }

    /// Draws the window, with `contents` clipped to `inside`.
    func draw(ctx: CGContext, contents: () -> Void) {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 34, color: CGColor(gray: 0, alpha: 0.5))
        ctx.setFillColor(CGColor(gray: 0.93, alpha: 1))
        ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 9, cornerHeight: 9, transform: nil))
        ctx.fillPath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.clip(to: inside)
        contents()
        ctx.restoreGState()
        for (i, hex) in [0xFF5F57, 0xFEBC2E, 0x28C840].enumerated() {
            ctx.setFillColor(hexColour(hex))
            ctx.fillEllipse(in: CGRect(x: frame.minX + 7 + Double(i) * 9, y: frame.minY + 5.5, width: 6, height: 6))
        }
        let text = SystemText(title, size: 10.5, weight: .bold, colour: CGColor(gray: 0.2, alpha: 1))
        text.draw(at: CGPoint(x: frame.midX - text.width / 2 + 10, y: frame.minY + 12.3), ctx: ctx)
    }
}

/// The dialog a Mac asks permission with: a cat's face as the app's icon, 2 lines of text and 2 buttons, the second
/// one blue. It is 236 by 138 points, which fits 2 lines of about 14 characters.
struct PermissionDialog {
    let origin: CGPoint
    let coat: Coat
    let lines: [String]
    var buttons = ["Don’t Allow", "Allow"]

    var frame: CGRect { CGRect(origin: origin, size: CGSize(width: 236, height: 138)) }

    /// A button's place, for the cursor to click.
    func button(_ i: Int) -> CGRect {
        CGRect(x: frame.minX + 14 + Double(i) * 107, y: frame.maxY - 47, width: 101, height: 33)
    }

    /// Draws it moved by `offset` and `scale` times its size, about its middle.
    func draw(offset: CGPoint = .zero, scale: Double = 1, ctx: CGContext) {
        let r = frame
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.translateBy(x: r.midX + offset.x, y: r.midY + offset.y)
        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: -r.midX, y: -r.midY)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 50, color: CGColor(gray: 0, alpha: 0.55))
        ctx.setFillColor(CGColor(gray: 0.955, alpha: 1))
        ctx.addPath(CGPath(roundedRect: r, cornerWidth: 18, cornerHeight: 18, transform: nil))
        ctx.fillPath()
        ctx.restoreGState()
        drawIcon(ctx: ctx)
        for (i, line) in lines.enumerated() {
            SystemText(line, size: 21, weight: .bold, colour: CGColor(gray: 0.1, alpha: 1))
                .draw(at: CGPoint(x: r.minX + 75, y: r.minY + 43 + Double(i) * 25), ctx: ctx)
        }
        for (i, title) in buttons.enumerated() {
            let b = button(i)
            ctx.setFillColor(i == 0 ? CGColor(gray: 0.85, alpha: 1) : hexColour(0x0A7AFF))
            ctx.addPath(CGPath(roundedRect: b, cornerWidth: 9, cornerHeight: 9, transform: nil))
            ctx.fillPath()
            let text = SystemText(
                title, size: 15, weight: .semibold, colour: CGColor(gray: i == 0 ? 0.1 : 1, alpha: 1))
            text.draw(at: CGPoint(x: b.midX - text.width / 2, y: b.midY + 5.3), ctx: ctx)
        }
    }

    private func drawIcon(ctx: CGContext) {
        let icon = CGRect(x: frame.minX + 14, y: frame.minY + 21, width: 50, height: 50)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: icon, cornerWidth: 12, cornerHeight: 12, transform: nil))
        ctx.clip()
        ctx.setFillColor(hexColour(0x4FA8E8))
        ctx.fill(icon)
        ctx.interpolationQuality = .none
        let layout = coat.layout
        let face = CGRect(
            x: icon.minX + 23 - Double(layout.width), y: icon.minY - 1 - Double(layout.headroom) * 2,
            width: Double(layout.width) * 2, height: Double(layout.height) * 2)
        drawImage(sprite("cat-\(coat.rawValue)-sit-0"), in: face, ctx: ctx)
        let eye = sprite(coat.face("eyes-hunting"))
        for (x, y) in layout.eyesAt {
            drawImage(
                eye,
                in: CGRect(
                    x: face.minX + Double(x) * 2, y: face.minY + Double(y) * 2, width: Double(eye.width) * 2,
                    height: Double(eye.height) * 2),
                ctx: ctx)
        }
        ctx.restoreGState()
    }
}
