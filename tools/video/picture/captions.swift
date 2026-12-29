// Pixel captions: a pixel font in a pixel dialogue box, to match the pixel cats. Each line drops in on the
// beat, the highlighted words stamp in last, and the video's hits knock the caption about.
// A video opts in through `pixelCaptions`. The others keep the white boxes of drawCaption, at the end of this file.

import AppKit
import CoreGraphics
import CoreText
import Foundation

/// The cat's outline colour and cream, for the box and the words.
let pixelPlum = CGColor(srgbRed: 59 / 255, green: 31 / 255, blue: 43 / 255, alpha: 1)
let pixelCream = CGColor(srgbRed: 1, green: 243 / 255, blue: 226 / 255, alpha: 1)

/// The pixel font: 9 rows a glyph. Lowercase sits on rows 2 to 6, with ascenders above and descenders below.
/// Capitals, digits and most punctuation are 7 rows tall; the rows under them are left empty.
let pixelGlyphs: [Character: [String]] = [
    "a": [".....", ".....", ".###.", "....#", ".####", "#...#", ".####"],
    "b": ["#....", "#....", "####.", "#...#", "#...#", "#...#", "####."],
    "c": [".....", ".....", ".###.", "#....", "#....", "#....", ".###."],
    "d": ["....#", "....#", ".####", "#...#", "#...#", "#...#", ".####"],
    "e": [".....", ".....", ".###.", "#...#", "#####", "#....", ".###."],
    "f": ["..##", ".#..", "####", ".#..", ".#..", ".#..", ".#.."],
    "g": [".....", ".....", ".####", "#...#", "#...#", "#...#", ".####", "....#", ".###."],
    "h": ["#....", "#....", "####.", "#...#", "#...#", "#...#", "#...#"],
    "i": [".#.", "...", "##.", ".#.", ".#.", ".#.", "###"],
    "j": ["..#", "...", ".##", "..#", "..#", "..#", "..#", "..#", "##."],
    "k": ["#...", "#...", "#..#", "#.#.", "##..", "#.#.", "#..#"],
    "l": ["##.", ".#.", ".#.", ".#.", ".#.", ".#.", "###"],
    "m": [".....", ".....", "##.#.", "#.#.#", "#.#.#", "#.#.#", "#.#.#"],
    "n": [".....", ".....", "####.", "#...#", "#...#", "#...#", "#...#"],
    "o": [".....", ".....", ".###.", "#...#", "#...#", "#...#", ".###."],
    "p": [".....", ".....", "####.", "#...#", "#...#", "#...#", "####.", "#....", "#...."],
    "q": [".....", ".....", ".####", "#...#", "#...#", "#...#", ".####", "....#", "....#"],
    "r": [".....", ".....", "#.##.", "##..#", "#....", "#....", "#...."],
    "s": [".....", ".....", ".####", "#....", ".###.", "....#", "####."],
    "t": ["....", ".#..", "####", ".#..", ".#..", ".#..", "..##"],
    "u": [".....", ".....", "#...#", "#...#", "#...#", "#..##", ".##.#"],
    "v": [".....", ".....", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
    "w": [".....", ".....", "#...#", "#...#", "#.#.#", "#.#.#", ".#.#."],
    "x": [".....", ".....", "#...#", ".#.#.", "..#..", ".#.#.", "#...#"],
    "y": [".....", ".....", "#...#", "#...#", "#...#", "#...#", ".####", "....#", ".###."],
    "z": [".....", ".....", "#####", "...#.", "..#..", ".#...", "#####"],
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
    "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
    "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
    "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
    "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "I": ["###", ".#.", ".#.", ".#.", ".#.", ".#.", "###"],
    "J": ["..###", "...#.", "...#.", "...#.", "...#.", "#..#.", ".##.."],
    "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    "M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
    "N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
    "Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
    "W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#"],
    "X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
    "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
    "Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
    "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
    "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
    "3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
    "4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
    "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
    "6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
    "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
    "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
    "9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
    "'": ["#", "#"],
    ".": [".", ".", ".", ".", ".", ".", "#"],
    ",": [".", ".", ".", ".", ".", ".", "#", "#"],
    "!": ["#", "#", "#", "#", "#", ".", "#"],
    "?": [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."],
    ":": [".", ".", ".", "#", ".", ".", "#"],
    "-": ["....", "....", "....", "####"],
    "(": ["..#", ".#.", "#..", "#..", "#..", "#..", "#..", ".#.", "..#"],
    ")": ["#..", ".#.", "..#", "..#", "..#", "..#", "..#", ".#.", "#.."],
    "#": [".#.#.", ".#.#.", "#####", ".#.#.", "#####", ".#.#.", ".#.#."],
    "\u{2665}": [".##.##.", "#######", "#######", "#######", ".#####.", "..###..", "...#..."],
    " ": ["..."],
]

/// A glyph's width in font pixels.
func pixelGlyphWidth(_ ch: Character) -> Int {
    guard let glyph = pixelGlyphs[ch] else { fatalError("The pixel font has no \"\(ch)\": add it to pixelGlyphs") }
    return glyph[0].count
}

/// Text's width in video pixels, with a font pixel between glyphs.
func pixelTextWidth(_ text: String, px: Double) -> Double {
    text.reduce(0.0) { $0 + Double(pixelGlyphWidth($1) + 1) * px } - px
}

/// Draws pixel text with the top of its ascenders at `origin`, in a context whose y axis points down.
func drawPixelText(_ text: String, at origin: CGPoint, px: Double, colour: CGColor, ctx: CGContext) {
    var x = origin.x
    ctx.setFillColor(colour)
    for ch in text {
        for (row, line) in pixelGlyphs[ch]!.enumerated() {
            for (column, pixel) in line.enumerated() where pixel == "#" {
                ctx.fill(CGRect(x: x + Double(column) * px, y: origin.y + Double(row) * px, width: px, height: px))
            }
        }
        x += Double(pixelGlyphWidth(ch) + 1) * px
    }
}

/// A box with stepped pixel corners, `s` video pixels a stair.
func pixelBoxPath(_ r: CGRect, step s: Double) -> CGPath {
    let corners: [(Double, Double)] = [
        (r.minX + 2 * s, r.minY), (r.maxX - 2 * s, r.minY), (r.maxX - 2 * s, r.minY + s), (r.maxX - s, r.minY + s),
        (r.maxX - s, r.minY + 2 * s), (r.maxX, r.minY + 2 * s), (r.maxX, r.maxY - 2 * s), (r.maxX - s, r.maxY - 2 * s),
        (r.maxX - s, r.maxY - s), (r.maxX - 2 * s, r.maxY - s), (r.maxX - 2 * s, r.maxY), (r.minX + 2 * s, r.maxY),
        (r.minX + 2 * s, r.maxY - s), (r.minX + s, r.maxY - s), (r.minX + s, r.maxY - 2 * s), (r.minX, r.maxY - 2 * s),
        (r.minX, r.minY + 2 * s), (r.minX + s, r.minY + 2 * s), (r.minX + s, r.minY + s), (r.minX + 2 * s, r.minY + s),
    ]
    let path = CGMutablePath()
    path.addLines(between: corners.map { CGPoint(x: $0.0, y: $0.1) })
    path.closeSubpath()
    return path
}

/// One line of a pixel caption: its plain and highlighted runs, apart so the highlight can land later.
struct PixelCaptionLine {
    struct Run {
        let text: String
        let x: Double
        let width: Double
        let highlighted: Bool
    }

    let runs: [Run]
    let width: Double
    /// Video pixels per font pixel: smaller for a line starting with ~.
    let px: Double
    let small: Bool
    var hasPlain: Bool { runs.contains { !$0.highlighted } }
    var hasHighlight: Bool { runs.contains { $0.highlighted } }

    init(_ raw: Substring) {
        small = raw.hasPrefix("~")
        px = small ? 6 : 8
        var runs: [Run] = []
        var x = 0.0
        for (i, part) in (small ? raw.dropFirst() : raw).components(separatedBy: "*").enumerated() where !part.isEmpty {
            let width = pixelTextWidth(part, px: px)
            runs.append(Run(text: part, x: x, width: width, highlighted: i % 2 == 1))
            x += width + px
        }
        self.runs = runs
        width = max(0, x - px)
    }
}

/// A video's captions in the pixel look, with the moments that knock them.
struct PixelCaptions {
    let captions: [(start: Double, lines: [PixelCaptionLine])]
    /// The video's hits: each jolts a caption that has been still for half a second. Big ones jolt harder.
    let hits: [(at: Double, big: Bool)]
    /// Captions starting at these times land with an impact frame instead of dropping in.
    let impacts: [Double]
    /// From when the caption pulses on each kick: the drop, unless the video's music is silent then.
    let pulseFrom: Double
    /// How long a line takes to fade in as it arrives. 0 shows it whole on its first frame, to be in time with a voice.
    let fadeIn: Double
    /// Highlighted words drawn in their own colour rather than the accent, by their text.
    let colours: [String: CGColor]
    /// The box look, or the title look of `title-captions.swift`.
    let style: PixelCaptionStyle
    /// Title captions that sit somewhere else, by when they start: where their top is, and how far right of the middle
    /// they are, in video pixels. The rest go at `top`, in the middle.
    let places: [Double: (top: Double, shift: Double)]
    /// Title captions starting at these times replace the one before in a single frame, with no squash, for a hard cut.
    let cuts: [Double]
    /// How many times its size an impact title's big word starts at. A wide one needs less, to stay on the screen.
    let slam: Double
    /// The title look's rows for each caption, worked out once.
    let titleRows: [[TitleRow]]

    static let top = 290.0
    static let padX = 38.0
    static let padY = 22.0
    /// Video pixels per stair of the box's corners, and the width of its border.
    static let step = 8.0
    /// Each line's resting tilt in degrees, alternating like stickers slapped on.
    static let tilts = [-1.2, 1.0, -0.8]

    init(
        _ captions: [(Double, String)], hits: [(at: Double, big: Bool)], impacts: [Double] = [],
        pulseFrom: Double = Music.drop, fadeIn: Double = 0.05, colours: [String: CGColor] = [:],
        style: PixelCaptionStyle = .title, places: [Double: (top: Double, shift: Double)] = [:],
        cuts: [Double] = [], slam: Double = 1.45
    ) {
        self.captions = captions.map { ($0.0, $0.1.split(separator: "\n").map(PixelCaptionLine.init)) }
        self.style = style
        titleRows = style == .title ? captions.map { TitleRow.rows($0.1) } : []
        self.hits = hits
        self.impacts = impacts
        self.pulseFrom = pulseFrom
        self.fadeIn = fadeIn
        self.colours = colours
        self.places = places
        self.cuts = cuts
        self.slam = slam
    }

    /// When a line's box arrives: an eighth note after the line above.
    static func lineStart(_ i: Int) -> Double { Double(i) * 0.25 }

    /// When a line's highlighted words stamp in: a beat after their box, or with it when the line has no other
    /// words or the caption lands with an impact.
    static func stampStart(_ line: PixelCaptionLine, _ i: Int, impact: Bool) -> Double {
        lineStart(i) + (line.hasPlain && !impact ? 0.5 : 0)
    }

    /// How long after it starts a caption is fully in and still.
    static func settled(_ lines: [PixelCaptionLine], impact: Bool) -> Double {
        lines.enumerated().map { i, line in
            max(lineStart(i) + 0.3, line.hasHighlight ? stampStart(line, i, impact: impact) + 0.25 : 0)
        }.max() ?? 0
    }

    func draw(_ t: Double, ctx: CGContext) {
        guard let index = captions.lastIndex(where: { $0.start <= t }) else { return }
        let caption = captions[index]
        // The caption before squashes out as this one arrives.
        if style == .box && index > 0 && t - caption.start < 0.15 {
            let old = captions[index - 1]
            draw(old.lines, start: old.start, age: .infinity, exit: (t - caption.start) / 0.15, t: t, ctx: ctx)
        }
        // The first caption is all there from frame 0, which TikTok uses as the cover by default.
        let age = caption.start == 0 ? .infinity : t - caption.start
        if style == .title {
            if index > 0 && t - caption.start < 0.15 && !cuts.contains(caption.start) {
                drawTitle(index - 1, age: .infinity, exit: (t - caption.start) / 0.15, t: t, ctx: ctx)
            }
            drawTitle(index, age: age, exit: nil, t: t, ctx: ctx)
            return
        }
        draw(caption.lines, start: caption.start, age: age, exit: nil, t: t, ctx: ctx)
    }

    /// How the video's hits and the kicks after the drop knock a caption that has been still for half a second.
    func knocks(_ t: Double, quietUntil: Double) -> (jolt: Double, bounce: Double, knock: Double) {
        var jolt = 0.0
        var bounce = 1.0
        var knock = 0.0
        for hit in hits where t >= hit.at && t - hit.at < 0.4 && hit.at >= quietUntil {
            let h = t - hit.at
            jolt += (hit.big ? 24 : 14) * exp(-h * 12) * sin(h * 55)
            bounce *= 1 + (hit.big ? 0.08 : 0.045) * exp(-h * 12) * cos(h * 30)
            knock += (hit.big ? 2.5 : 1.5) * exp(-h * 12) * sin(h * 40)
        }
        // A small pulse on each kick after the drop.
        let kick = (t / 0.5).rounded(.down) * 0.5
        if t >= pulseFrom && kick >= quietUntil { bounce *= 1 + 0.025 * exp(-(t - kick) * 14) }
        return (jolt, bounce, knock)
    }

    private func draw(_ lines: [PixelCaptionLine], start: Double, age: Double, exit: Double?, t: Double, ctx: CGContext)
    {
        // Nothing moves until the caption has been still for half a second.
        let impact = impacts.contains(start)
        let quietUntil = start + Self.settled(lines, impact: impact) + 0.5
        let (jolt, bounce, knock) = exit == nil ? knocks(t, quietUntil: quietUntil) : (0, 1, 0)

        var y = Self.top
        for (i, line) in lines.enumerated() {
            let ascent = 7 * line.px
            let height = 9 * line.px + Self.padY * 2
            let width = line.width + Self.padX * 2
            defer { y += height - 4 }
            let la = age - Self.lineStart(i)
            guard la >= 0 else { continue }

            // Drops in from above with an overshoot, tilted 3 times as far as it settles.
            let u = clamp01(la / 0.2)
            var drop = -50 * (1 - easeOut(u))
            var scale = lerp(0.55, 1, easeOutBack(u))
            var alpha = fadeIn > 0 ? clamp01(la / fadeIn) : 1
            let tilt = Self.tilts[i % Self.tilts.count] * (1 + 2 * (1 - easeOut(clamp01(la / 0.3)))) + knock
            if impact {
                // An impact frame: oversized for 3 frames, then settling.
                drop = 0
                scale = la < 0.1 ? 1.45 : lerp(1.45, 1, easeOutBack(clamp01((la - 0.1) / 0.2)))
            }
            var scaleX = scale * bounce
            var scaleY = scale * bounce
            if let exit {
                scaleX *= 1 + 0.15 * exit
                scaleY *= 1 - exit
                alpha *= 1 - exit
            }

            ctx.saveGState()
            ctx.setAlpha(alpha)
            ctx.translateBy(x: Double(videoWidth) / 2 + jolt, y: y + height / 2 + drop)
            ctx.rotate(by: tilt * .pi / 180)
            ctx.scaleBy(x: scaleX, y: scaleY)
            let box = CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
            drawBox(box, ctx: ctx)

            for run in line.runs {
                var stamp = (x: 1.0, y: 1.0)
                if run.highlighted && line.hasPlain && !impact {
                    let sa = age - Self.stampStart(line, i, impact: impact)
                    guard sa >= 0 else { continue }
                    // Stamps in big, squashes flat as it lands, then springs back.
                    let size = sa < 0.06 ? 1.45 : lerp(1.45, 1, easeOutBack(clamp01((sa - 0.06) / 0.18)))
                    let squash = 0.18 * exp(-max(0, sa - 0.06) * 18)
                    stamp = (size * (1 + squash), size * (1 - squash))
                }
                ctx.saveGState()
                ctx.translateBy(x: box.minX + Self.padX + run.x + run.width / 2, y: box.minY + Self.padY + ascent / 2)
                ctx.scaleBy(x: stamp.x, y: stamp.y)
                let colour =
                    run.highlighted ? colours[run.text] ?? accent : pixelPlum.copy(alpha: line.small ? 0.75 : 1)!
                drawPixelText(
                    run.text, at: CGPoint(x: -run.width / 2, y: -ascent / 2), px: line.px, colour: colour, ctx: ctx)
                ctx.restoreGState()
            }
            ctx.restoreGState()
        }
    }

    /// The pixel dialogue box: a hard shadow, a plum border and a cream inside.
    private func drawBox(_ box: CGRect, ctx: CGContext) {
        let s = Self.step
        ctx.setFillColor(pixelPlum.copy(alpha: 0.55)!)
        ctx.addPath(pixelBoxPath(box.offsetBy(dx: s, dy: s), step: s))
        ctx.fillPath()
        ctx.setFillColor(pixelPlum)
        ctx.addPath(pixelBoxPath(box, step: s))
        ctx.fillPath()
        ctx.setFillColor(pixelCream)
        ctx.addPath(pixelBoxPath(box.insetBy(dx: s, dy: s), step: s))
        ctx.fillPath()
    }
}

// MARK: - White boxes

struct CaptionLine {
    let line: CTLine
    let width: Double
    let ascent: Double
    let descent: Double
    let small: Bool
}

func layOut(_ text: String) -> [CaptionLine] {
    text.split(separator: "\n").map { raw in
        let small = raw.hasPrefix("~")
        let body = small ? String(raw.dropFirst()) : String(raw)
        let font = NSFont.systemFont(ofSize: small ? 50 : 64, weight: small ? .semibold : .black)
        let colour = small ? CGColor(gray: 0.28, alpha: 1) : ink
        let attributed = NSMutableAttributedString()
        for (i, part) in body.components(separatedBy: "*").enumerated() {
            attributed.append(
                NSAttributedString(
                    string: part,
                    attributes: [
                        .font: font,
                        NSAttributedString.Key(kCTForegroundColorAttributeName as String): i % 2 == 1 ? accent : colour,
                    ]))
        }
        let line = CTLineCreateWithAttributedString(attributed)
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        let lineWidth = CTLineGetTypographicBounds(line, &ascent, &descent, nil)
        return CaptionLine(line: line, width: lineWidth, ascent: ascent, descent: descent, small: small)
    }
}

extension Video {
    var pixelCaptions: PixelCaptions? { nil }
}

let laidCaptions = video.captions.map { ($0.0, layOut($0.1)) }
/// Videos whose captions use the pixel look in captions.swift. The others keep the white boxes.
let pixelCaptions = video.pixelCaptions

/// A caption in the style of TikTok's own text: each line on a white rounded box, popping in.
func drawCaption(_ lines: [CaptionLine], age: Double, ctx: CGContext) {
    let top = 290.0
    let padX = 30.0
    let padY = 14.0
    let boxHeights = lines.map { $0.ascent + $0.descent + padY * 2 }
    let middle = top + boxHeights.reduce(0, +) / 2
    let pop = age < 0.18 ? lerp(0.6, 1, easeOutBack(age / 0.18)) : 1

    ctx.saveGState()
    ctx.setAlpha(clamp01(age / 0.05))
    ctx.translateBy(x: width / 2, y: middle)
    ctx.scaleBy(x: pop, y: pop)
    ctx.translateBy(x: -width / 2, y: -middle)

    var y = top
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 24, color: CGColor(gray: 0, alpha: 0.3))
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    for (line, boxHeight) in zip(lines, boxHeights) {
        let box = CGRect(x: width / 2 - line.width / 2 - padX, y: y, width: line.width + padX * 2, height: boxHeight)
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.addPath(CGPath(roundedRect: box, cornerWidth: 22, cornerHeight: 22, transform: nil))
        ctx.fillPath()
        y += boxHeight - 6
    }
    ctx.endTransparencyLayer()
    ctx.restoreGState()

    y = top
    for (line, boxHeight) in zip(lines, boxHeights) {
        ctx.saveGState()
        ctx.translateBy(x: width / 2 - line.width / 2, y: y + padY + line.ascent)
        ctx.scaleBy(x: 1, y: -1)
        ctx.textPosition = .zero
        CTLineDraw(line.line, ctx)
        ctx.restoreGState()
        y += boxHeight - 6
    }
    ctx.restoreGState()
}
