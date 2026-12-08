// Draws the video's text overlays as 1080x1920 PNGs with a transparent background.
// White, with a soft shadow, kept inside TikTok's safe area: in the top third, clear of the buttons on the
// right and the caption at the bottom. AppKit draws the emoji in colour.
//
//     swift tools/tribute/text.swift <out-dir> [<name> <line|line>]...
//
// With no name and lines, it draws the tribute's overlays.
import AppKit

let width = 1080
let height = 1920
// The text block's centre line, left of the frame's middle so it stays clear of the buttons on the right.
let centreX: CGFloat = 510
let maxWidth: CGFloat = 860
let top: CGFloat = 250

let overlays: [(String, [String])] = [
    ("text-1.png", ["@sophiemeganmakesart", "painted my cat Hazel 🎨"]),
    ("text-2.png", ["from this photo…"]),
    ("text-3.png", ["thank you Sophie ❤️"]),
]

func draw(_ lines: [String], to path: String) {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)

    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let font = NSFont.systemFont(ofSize: 72, weight: .bold)
    // 2 shadows: a wide soft one for the glow, and a tight one so the edges read on a pale wall.
    let wide = NSShadow()
    wide.shadowColor = NSColor(white: 0, alpha: 0.55)
    wide.shadowBlurRadius = 18
    wide.shadowOffset = NSSize(width: 0, height: -3)
    let tight = NSShadow()
    tight.shadowColor = NSColor(white: 0, alpha: 0.45)
    tight.shadowBlurRadius = 4
    tight.shadowOffset = NSSize(width: 0, height: -2)

    var y = CGFloat(height) - top
    for line in lines {
        for shadow in [wide, tight] {
            let text = NSAttributedString(
                string: line,
                attributes: [
                    .font: font, .foregroundColor: NSColor.white, .paragraphStyle: paragraph, .shadow: shadow,
                ])
            let size = text.boundingRect(with: NSSize(width: maxWidth, height: 400), options: .usesLineFragmentOrigin)
            precondition(size.width <= maxWidth, "\(line) is too wide")
            text.draw(
                with: NSRect(x: centreX - maxWidth / 2, y: y - size.height, width: maxWidth, height: size.height),
                options: .usesLineFragmentOrigin)
        }
        y -= font.ascender - font.descender + 14
    }

    let image = context.makeImage()!
    let destination = CGImageDestinationCreateWithURL(
        URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    CGImageDestinationFinalize(destination)
}

let arguments = CommandLine.arguments
let out = arguments[1]
let given = stride(from: 2, to: arguments.count - 1, by: 2).map {
    (arguments[$0], arguments[$0 + 1].split(separator: "|").map(String.init))
}
for (name, lines) in given.isEmpty ? overlays : given {
    draw(lines, to: "\(out)/\(name)")
}
