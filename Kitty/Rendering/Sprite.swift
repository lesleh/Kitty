import AppKit
import SwiftUI

/// One pixel-art image from the asset catalog. The images come from `tools/art/build.py`.
struct Sprite {
    let image: CGImage
    /// The columns of the bottom row that get a ground shadow. The renderer draws the shadow,
    /// so it stays on the ground when the pet hops.
    let shadow: Range<Int>?

    var width: Int { image.width }
    var height: Int { image.height }

    init(_ name: String, shadow: Range<Int>? = nil) {
        guard let image = NSImage(named: name)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            fatalError("The asset catalog has no image called \(name). Run tools/art/build.py.")
        }
        self.image = image
        self.shadow = shadow
    }
}

/// A picture one bitmap pixel to each sprite pixel, drawn from the top-left. Views show it scaled up with no
/// smoothing. A SwiftUI `Canvas` would do the same, but the first one in the app holds over 100 MB of graphics memory.
struct SpriteBitmap {
    private let context: CGContext

    init(width: Int, height: Int) {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
            let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else {
            fatalError("Could not make a \(width) by \(height) bitmap.")
        }
        context.interpolationQuality = .none
        context.setShouldAntialias(false)
        self.context = context
    }

    /// Draws a sprite with its top-left corner at pixel x, y, mirrored left to right when `flipped`.
    func draw(_ sprite: Sprite, x: Int, y: Int, flipped: Bool = false) {
        // Core Graphics counts rows from the bottom.
        let rect = CGRect(x: x, y: context.height - y - sprite.height, width: sprite.width, height: sprite.height)
        context.saveGState()
        defer { context.restoreGState() }
        if flipped {
            context.translateBy(x: rect.minX + rect.maxX, y: 0)
            context.scaleBy(x: -1, y: 1)
        }
        context.draw(sprite.image, in: rect)
    }

    /// Fills a rectangle of pixels whose top-left corner is at x, y.
    func fill(x: Int, y: Int, width: Int, height: Int, with color: CGColor) {
        context.setFillColor(color)
        context.fill(CGRect(x: x, y: context.height - y - height, width: width, height: height))
    }

    /// The picture so far.
    func makeImage() -> CGImage {
        guard let image = context.makeImage() else { fatalError("Could not read back a bitmap.") }
        return image
    }
}

/// A sprite bitmap with each of its pixels shown as a sharp `scale`-point square.
struct PixelImage: View {
    let image: CGImage
    let scale: CGFloat

    var body: some View {
        Image(decorative: image, scale: 1)
            .resizable()
            .interpolation(.none)
            .frame(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
    }
}
