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

extension GraphicsContext {
    /// Draws a sprite with its top-left corner at grid pixel x, y, each sprite pixel a `scale`-point square.
    func draw(_ sprite: Sprite, x: Int, y: Int, scale: CGFloat, flipped: Bool = false) {
        let rect = CGRect(
            x: CGFloat(x) * scale, y: CGFloat(y) * scale,
            width: CGFloat(sprite.width) * scale, height: CGFloat(sprite.height) * scale)
        withCGContext { context in
            // Core Graphics draws images bottom-up and this context runs top-down, so flip it back.
            context.interpolationQuality = .none
            context.setShouldAntialias(false)
            context.translateBy(x: flipped ? rect.maxX : rect.minX, y: rect.maxY)
            context.scaleBy(x: flipped ? -1 : 1, y: -1)
            context.draw(sprite.image, in: CGRect(origin: .zero, size: rect.size))
        }
    }
}
