import AppKit
import SwiftUI
import Testing

@testable import Kitty

@MainActor
struct SpriteTests {
    @Test func imagesKeepTheirExactColours() throws {
        let eye = try pixels(of: Sprite("cat-eyes-open-middle-middle").image)
        #expect(eye[0][0] == [0, 0, 0, 0])
        #expect(eye[0][1] == [59, 31, 43, 255])
        #expect(eye[1][1] == [255, 255, 255, 255])
        #expect(eye[2][2] == [26, 19, 38, 255])
    }

    @Test func everyFrameOfEveryPetIsTheSameSize() {
        for pet in Pet.allCases {
            let size = pet.art.frames("sit")[0]
            for (name, frames) in pet.art.animations {
                for frame in frames {
                    #expect(frame.width == size.width && frame.height == size.height, "\(pet) \(name.rawValue)")
                }
            }
        }
    }

    @Test(arguments: [false, true])
    func drawsEachSpritePixelAsASharpSquare(flipped: Bool) throws {
        let sprite = CatArt.ginger.frames("walk")[0]
        let scale = 4
        let source = try pixels(of: sprite.image)
        let bitmap = SpriteBitmap(width: sprite.width, height: sprite.height)
        bitmap.draw(sprite, x: 0, y: 0, flipped: flipped)
        let renderer = ImageRenderer(content: PixelImage(image: bitmap.makeImage(), scale: CGFloat(scale)))
        renderer.scale = 1
        let drawn = try pixels(of: try #require(renderer.cgImage))

        var wrong: [String] = []
        for y in 0..<sprite.height {
            for x in 0..<sprite.width {
                let expected = source[y][flipped ? sprite.width - 1 - x : x]
                for dy in 0..<scale {
                    for dx in 0..<scale {
                        let actual = drawn[y * scale + dy][x * scale + dx]
                        if zip(actual, expected).contains(where: { abs(Int($0) - Int($1)) > 2 }) {
                            wrong.append("(\(x), \(y)) +\(dx),\(dy): \(actual) not \(expected)")
                        }
                    }
                }
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count) wrong pixels, starting \(wrong.prefix(5))")
    }

    @Test func bitmapsCountPixelsFromTheTopLeft() throws {
        let sprite = CatArt.ginger.frames("walk")[0]
        let bitmap = SpriteBitmap(width: sprite.width + 3, height: sprite.height + 5)
        bitmap.draw(sprite, x: 3, y: 5)
        bitmap.fill(x: 0, y: 0, width: 1, height: 1, with: CGColor(gray: 0, alpha: 1))
        let source = try pixels(of: sprite.image)
        let drawn = try pixels(of: bitmap.makeImage())

        #expect(drawn[0][0] == [0, 0, 0, 255])
        #expect(drawn[0][1] == [0, 0, 0, 0])
        #expect(Array(drawn[5...].map { Array($0[3...]) }) == source)
    }

    /// Premultiplied sRGB bytes for each pixel, rows from the top.
    private func pixels(of image: CGImage) throws -> [[[UInt8]]] {
        let width = image.width
        let height = image.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try #require(
                CGContext(
                    data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                    bytesPerRow: width * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return (0..<height).map { y in
            (0..<width).map { x in Array(bytes[(y * width + x) * 4..<(y * width + x) * 4 + 4]) }
        }
    }
}
