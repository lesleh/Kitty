// Loading the sprites, from the app's asset catalog or a video's stages folder, and drawing them as pixel art.

import CoreGraphics
import Foundation
import ImageIO

func loadImage(_ url: URL) -> CGImage {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
        let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { fatalError("Cannot read the image at \(url.path)") }
    return image
}

var spriteCache: [String: CGImage] = [:]

/// A sprite by its asset name: the video's own if it has one, or else the app's, from its asset catalog. The older
/// videos get Benjie and Hazel as they used to look.
func sprite(_ name: String) -> CGImage {
    if let image = spriteCache[name] { return image }
    if let stage = stages?.appendingPathComponent("\(name).png"), FileManager.default.fileExists(atPath: stage.path) {
        spriteCache[name] = loadImage(stage)
        return spriteCache[name]!
    }
    if usesOldCats, isRedrawn(name) {
        spriteCache[name] = loadImage(oldCats.appendingPathComponent("\(name).png"))
        return spriteCache[name]!
    }
    let group = name.hasPrefix("toy-") ? "Toys" : name.hasPrefix("mouse-") ? "Mouse" : "Cat"
    let folder = repo.appendingPathComponent("Kitty/Assets.xcassets/\(group)/\(name).imageset")
    guard
        let file = try? FileManager.default.contentsOfDirectory(atPath: folder.path).first(where: {
            $0.hasSuffix(".png")
        })
    else { fatalError("The asset catalog has no image called \(name)") }
    let image = loadImage(folder.appendingPathComponent(file))
    spriteCache[name] = image
    return image
}

/// Draws an image with its top-left corner at the rect's origin, in a context whose y axis points down.
func drawImage(_ image: CGImage, in rect: CGRect, flipped: Bool = false, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: flipped ? rect.maxX : rect.minX, y: rect.maxY)
    ctx.scaleBy(x: flipped ? -1 : 1, y: -1)
    ctx.draw(image, in: CGRect(origin: .zero, size: rect.size))
    ctx.restoreGState()
}

func drawSprite(_ name: String, x: Double, y: Double, flipped: Bool = false, scale: Double = 1, ctx: CGContext) {
    let image = sprite(name)
    let w = Double(image.width) * spritePixel
    let h = Double(image.height) * spritePixel
    // Scale about the sprite's middle, for the pop-in of effects.
    let rect = CGRect(x: x + w * (1 - scale) / 2, y: y + h * (1 - scale) / 2, width: w * scale, height: h * scale)
    // Sprites are pixel art, so never smooth them, whatever the caller last set.
    ctx.saveGState()
    ctx.interpolationQuality = .none
    drawImage(image, in: rect, flipped: flipped, ctx: ctx)
    ctx.restoreGState()
}
