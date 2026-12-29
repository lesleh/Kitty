// The title look for pixel captions: no box, small bold lead words over a big highlighted word in pixel bands,
// with a hard outline and drop shadow. The big word's letters drop in one by one and hop on the beat.
// It is the default. A video opts out with `PixelCaptions(..., style: .box)`.

import CoreGraphics
import Foundation

enum PixelCaptionStyle {
    /// Cream dialogue boxes, one a line.
    case box
    /// No box: the highlighted words big, the rest small.
    case title
}

/// The title look's bold font, with 2-pixel stems. Rows line up with `pixelGlyphs`, and any other character
/// falls back to its regular glyph.
let titleGlyphs: [Character: [String]] = [
    "a": ["......", "......", ".####.", "....##", ".#####", "##..##", ".#####"],
    "b": ["##....", "##....", "#####.", "##..##", "##..##", "##..##", "#####."],
    "c": ["......", "......", ".####.", "##....", "##....", "##....", ".####."],
    "d": ["....##", "....##", ".#####", "##..##", "##..##", "##..##", ".#####"],
    "e": ["......", "......", ".####.", "##..##", "######", "##....", ".####."],
    "f": ["..###", ".##..", "####.", ".##..", ".##..", ".##..", ".##.."],
    "g": ["......", "......", ".#####", "##..##", "##..##", ".#####", "....##", ".####."],
    "h": ["##....", "##....", "#####.", "##..##", "##..##", "##..##", "##..##"],
    "i": ["##", "..", "##", "##", "##", "##", "##"],
    "j": ["..##", "....", "..##", "..##", "..##", "..##", "..##", "###."],
    "k": ["##....", "##....", "##..##", "##.##.", "####..", "##.##.", "##..##"],
    "l": ["##.", "##.", "##.", "##.", "##.", "##.", ".##"],
    "m": [".......", ".......", "######.", "##.#.##", "##.#.##", "##.#.##", "##.#.##"],
    "n": ["......", "......", "#####.", "##..##", "##..##", "##..##", "##..##"],
    "o": ["......", "......", ".####.", "##..##", "##..##", "##..##", ".####."],
    "p": ["......", "......", "#####.", "##..##", "##..##", "#####.", "##....", "##...."],
    "q": ["......", "......", ".#####", "##..##", "##..##", ".#####", "....##", "....##"],
    "r": [".....", ".....", "##.##", "####.", "##...", "##...", "##..."],
    "s": ["......", "......", ".#####", "##....", ".####.", "....##", "#####."],
    "t": [".##..", ".##..", "#####", ".##..", ".##..", ".##..", "..###"],
    "u": ["......", "......", "##..##", "##..##", "##..##", "##..##", ".#####"],
    "v": ["......", "......", "##..##", "##..##", "##..##", ".####.", "..##.."],
    "w": [".......", ".......", "##...##", "##...##", "##.#.##", "#######", ".##.##."],
    "x": ["......", "......", "##..##", ".####.", "..##..", ".####.", "##..##"],
    "y": ["......", "......", "##..##", "##..##", "##..##", ".#####", "....##", ".####."],
    "z": ["......", "......", "######", "...##.", "..##..", ".##...", "######"],
    "A": [".####.", "##..##", "##..##", "######", "##..##", "##..##", "##..##"],
    "B": ["#####.", "##..##", "##..##", "#####.", "##..##", "##..##", "#####."],
    "C": [".####.", "##..##", "##....", "##....", "##....", "##..##", ".####."],
    "D": ["#####.", "##..##", "##..##", "##..##", "##..##", "##..##", "#####."],
    "E": ["######", "##....", "##....", "#####.", "##....", "##....", "######"],
    "F": ["######", "##....", "##....", "#####.", "##....", "##....", "##...."],
    "G": [".####.", "##..##", "##....", "##.###", "##..##", "##..##", ".#####"],
    "H": ["##..##", "##..##", "##..##", "######", "##..##", "##..##", "##..##"],
    "I": ["######", "..##..", "..##..", "..##..", "..##..", "..##..", "######"],
    "J": ["....##", "....##", "....##", "....##", "....##", "##..##", ".####."],
    "K": ["##..##", "##.##.", "####..", "###...", "####..", "##.##.", "##..##"],
    "L": ["##....", "##....", "##....", "##....", "##....", "##....", "######"],
    "M": ["##...##", "###.###", "#######", "##.#.##", "##...##", "##...##", "##...##"],
    "N": ["##..##", "###.##", "######", "##.###", "##..##", "##..##", "##..##"],
    "O": [".####.", "##..##", "##..##", "##..##", "##..##", "##..##", ".####."],
    "P": ["#####.", "##..##", "##..##", "#####.", "##....", "##....", "##...."],
    "Q": [".####.", "##..##", "##..##", "##..##", "##.###", "##..##", ".###.#"],
    "R": ["#####.", "##..##", "##..##", "#####.", "####..", "##.##.", "##..##"],
    "S": [".####.", "##..##", "##....", ".####.", "....##", "##..##", ".####."],
    "T": ["######", "..##..", "..##..", "..##..", "..##..", "..##..", "..##.."],
    "U": ["##..##", "##..##", "##..##", "##..##", "##..##", "##..##", ".####."],
    "V": ["##..##", "##..##", "##..##", "##..##", "##..##", ".####.", "..##.."],
    "W": ["##...##", "##...##", "##...##", "##.#.##", "#######", "###.###", "##...##"],
    "X": ["##..##", "##..##", ".####.", "..##..", ".####.", "##..##", "##..##"],
    "Y": ["##..##", "##..##", "##..##", ".####.", "..##..", "..##..", "..##.."],
    "Z": ["######", "....##", "...##.", "..##..", ".##...", "##....", "######"],
    "0": [".####.", "##..##", "##.###", "###.##", "##..##", "##..##", ".####."],
    "1": ["..##..", ".###..", "..##..", "..##..", "..##..", "..##..", "######"],
    "2": [".####.", "##..##", "....##", "...##.", "..##..", ".##...", "######"],
    "3": [".####.", "##..##", "....##", "..###.", "....##", "##..##", ".####."],
    "4": ["...###", "..####", ".##.##", "##..##", "######", "....##", "....##"],
    "5": ["######", "##....", "#####.", "....##", "....##", "##..##", ".####."],
    "6": [".####.", "##....", "#####.", "##..##", "##..##", "##..##", ".####."],
    "7": ["######", "....##", "...##.", "..##..", ".##...", ".##...", ".##..."],
    "8": [".####.", "##..##", "##..##", ".####.", "##..##", "##..##", ".####."],
    "9": [".####.", "##..##", "##..##", ".#####", "....##", "....##", ".####."],
    " ": ["..."],
    "!": ["##", "##", "##", "##", "##", "..", "##"],
    "'": ["##", "##", "#."],
    "+": ["......", "......", "..##..", "..##..", "######", "..##..", "..##.."],
    ",": ["..", "..", "..", "..", "..", "##", "##", "#."],
    ".": ["..", "..", "..", "..", "..", "##", "##"],
    "=": ["......", "......", "......", "######", "......", "######", "......"],
    "?": [".####.", "##..##", "...##.", "..##..", "..##..", "......", "..##.."],
]

/// One font pixel of a title row: its column and row, its row in the glyph for the colour bands, and its letter.
struct TitleCell: Hashable {
    let c: Int
    let r: Int
    let band: Int
    let glyph: Int
}

/// One row of a title caption: lead words, a big highlighted word, or a line with no highlight.
struct TitleRow {
    enum Kind { case lead, big, plain }

    let text: String
    let kind: Kind
    /// Video pixels per font pixel.
    let px: Double
    /// Drawn paler, for a line starting with ~.
    let small: Bool
    /// Fill and outline cells by letter.
    let fill: [[TitleCell]]
    let outline: [[TitleCell]]
    let widthCells: Int
    /// When the row arrives, after its caption starts.
    let start: Double

    /// The widest a row may be, inside TikTok's clear area.
    static let maxWidth = 760.0
    static let gap = 10.0
    static let letterGap = 0.035

    var height: Double { Double(10 + 2) * px }
    var letters: Int { fill.count }

    init(_ text: String, kind: Kind, small: Bool, start: Double) {
        self.text = text
        self.kind = kind
        self.small = small
        self.start = start
        let (cells, width) = Self.cells(text)
        fill = cells
        outline = cells.map(Self.dilate)
        widthCells = width
        switch kind {
        case .big: px = max(6, min(small ? 10 : 16, (Self.maxWidth / Double(width + 2)).rounded(.down)))
        case .lead: px = small ? 6 : 7
        case .plain: px = small ? 6 : 9
        }
    }

    /// Font cells for each letter, from the bold font where it has the character.
    static func cells(_ text: String) -> ([[TitleCell]], Int) {
        var letters: [[TitleCell]] = []
        var x = 0
        for (i, ch) in text.enumerated() {
            guard let glyph = titleGlyphs[ch] ?? pixelGlyphs[ch] else {
                fatalError("The pixel font has no \"\(ch)\": add it to pixelGlyphs")
            }
            var cells: [TitleCell] = []
            for (r, line) in glyph.enumerated() {
                for (c, pixel) in line.enumerated() where pixel == "#" {
                    cells.append(TitleCell(c: x + c, r: r, band: r, glyph: i))
                }
            }
            letters.append(cells)
            x += glyph[0].count + 1
        }
        return (letters, max(0, x - 1))
    }

    /// A letter's outline: every cell next to it, corners included.
    static func dilate(_ cells: [TitleCell]) -> [TitleCell] {
        var out = Set<TitleCell>()
        for p in cells {
            for dc in -1...1 {
                for dr in -1...1 { out.insert(TitleCell(c: p.c + dc, r: p.r + dr, band: 0, glyph: p.glyph)) }
            }
        }
        return Array(out)
    }

    /// Splits a caption into rows in reading order: plain runs as lead words, highlighted runs as big words.
    static func rows(_ caption: String) -> [TitleRow] {
        var rows: [TitleRow] = []
        var at = 0.0
        for raw in caption.split(separator: "\n") {
            let small = raw.hasPrefix("~")
            let parts = (small ? raw.dropFirst() : raw).components(separatedBy: "*")
            let hasHighlight = parts.count > 1
            for (i, part) in parts.enumerated() {
                let text = part.trimmingCharacters(in: .whitespaces)
                guard !text.isEmpty else { continue }
                let big = i % 2 == 1
                let kind: Kind = big ? .big : hasHighlight ? .lead : .plain
                // A big word lands a beat after its lead words. Other rows follow an eighth note apart.
                if !rows.isEmpty { at += big && rows.last?.kind == .lead ? 0.5 : 0.25 }
                rows.append(TitleRow(text, kind: kind, small: small, start: at))
            }
        }
        return rows
    }
}

extension PixelCaptions {
    static let titleShadow = CGColor(srgbRed: 30 / 255, green: 12 / 255, blue: 22 / 255, alpha: 0.85)

    /// Pixel bands from near white at the top of a glyph to the colour itself at the bottom.
    static func titleBands(_ base: CGColor) -> [CGColor] {
        let c = base.components ?? [1, 1, 1, 1]
        let whites = [0.9, 0.9, 0.75, 0.58, 0.42, 0.26, 0.1, 0, 0]
        return whites.map { w in
            CGColor(
                srgbRed: c[0] + (1 - c[0]) * w, green: c[1] + (1 - c[1]) * w, blue: c[2] + (1 - c[2]) * w, alpha: 1)
        }
    }

    /// How long after it starts a title caption is fully in and still.
    static func titleSettled(_ rows: [TitleRow], impact: Bool) -> Double {
        if impact { return 0.3 }
        return rows.map { $0.start + 0.25 + Double($0.letters) * ($0.kind == .big ? TitleRow.letterGap : 0) }.max() ?? 0
    }

    func drawTitle(_ index: Int, age: Double, exit: Double?, t: Double, ctx: CGContext) {
        let start = captions[index].start
        let rows = titleRows[index]
        let impact = impacts.contains(start)
        let quietUntil = start + Self.titleSettled(rows, impact: impact) + 0.5
        let (jolt, bounce, knock) = exit == nil ? knocks(t, quietUntil: quietUntil) : (0, 1, 0)
        // After the drop, every other letter of a big word hops on each beat, the other half on the next. They rest
        // on one baseline, because a lifted n reads as a capital.
        let kick = (t / 0.5).rounded(.down)
        let hopping = t >= pulseFrom && t >= quietUntil
        let phase = Int(kick) % 2
        let hop = hopping ? exp(-(t - kick * 0.5) * 18) : 0

        let place = places[start] ?? (top: Self.top, shift: 0)
        var y = place.top
        for (i, row) in rows.enumerated() {
            defer { y += row.height + TitleRow.gap }
            let ra = impact ? age : age - row.start
            guard ra >= 0 else { continue }
            let width = Double(row.widthCells) * row.px
            var scale = bounce
            var alpha = fadeIn > 0 ? clamp01(ra / fadeIn) : 1
            if impact && row.kind == .big {
                scale *= ra < 0.1 ? slam : lerp(slam, 1, easeOutBack(clamp01((ra - 0.1) / 0.2)))
            }
            var scaleY = scale
            if let exit {
                scaleY *= 1 - exit
                alpha *= 1 - exit
            }

            ctx.saveGState()
            ctx.setAlpha(alpha)
            ctx.translateBy(
                x: (Double(videoWidth) / 2 + place.shift + jolt).rounded(),
                y: (y + row.height / 2 + knock * 4).rounded())
            ctx.scaleBy(x: scale * (exit.map { 1 + 0.15 * $0 } ?? 1), y: scaleY)
            let origin = CGPoint(x: (-width / 2).rounded(), y: (-row.height / 2).rounded())

            // Each letter of a big word drops in after the last. Lead words drop in together.
            let drops: [Double] = (0..<row.letters).map { k in
                let lift = row.kind == .big && k % 2 == phase ? -(row.px * hop).rounded() : 0
                if impact { return lift }
                let la = ra - (row.kind == .big ? Double(k) * TitleRow.letterGap : 0)
                guard la >= 0 else { return .nan }
                let fall = row.kind == .big ? 90.0 : 40.0
                return lift + (-fall * (1 - easeOutBack(clamp01(la / 0.22)))).rounded()
            }
            let shadowOffset = row.kind == .big ? (1, 1) : (0, 1)
            let shadow = row.kind == .big ? Self.titleShadow : pixelPlum.copy(alpha: 0.6)!
            fillCells(row.outline, px: row.px, origin: origin, drops: drops, offset: shadowOffset, ctx: ctx) {
                _ in shadow
            }
            fillCells(row.outline, px: row.px, origin: origin, drops: drops, offset: (0, 0), ctx: ctx) { _ in
                pixelPlum
            }
            if row.kind == .big {
                let bands = Self.titleBands(colours[row.text] ?? accent)
                fillCells(row.fill, px: row.px, origin: origin, drops: drops, offset: (0, 0), ctx: ctx) {
                    bands[min(bands.count - 1, $0.band)]
                }
            } else {
                let white = CGColor(gray: 1, alpha: row.small ? 0.9 : 1)
                fillCells(row.fill, px: row.px, origin: origin, drops: drops, offset: (0, 0), ctx: ctx) { _ in white
                }
            }
            // A sparkle off the last big word, which flares on each beat once the caption is still.
            if row.kind == .big && i == rows.lastIndex(where: { $0.kind == .big }) && (impact || ra >= 0.4) {
                let flare = t >= quietUntil && t - (t / 0.5).rounded(.down) * 0.5 < 0.15
                drawSparkle(
                    at: CGPoint(x: origin.x + width + row.px * 1.5, y: origin.y - row.px * 0.5), arm: flare ? 2 : 1,
                    ctx: ctx)
            }
            ctx.restoreGState()
        }
    }

    private func fillCells(
        _ letters: [[TitleCell]], px: Double, origin: CGPoint, drops: [Double], offset: (Int, Int), ctx: CGContext,
        colour: (TitleCell) -> CGColor
    ) {
        for (k, cells) in letters.enumerated() where !drops[k].isNaN {
            for cell in cells {
                ctx.setFillColor(colour(cell))
                ctx.fill(
                    CGRect(
                        x: origin.x + Double(cell.c + offset.0) * px,
                        y: origin.y + drops[k] + Double(cell.r + offset.1) * px,
                        width: px, height: px))
            }
        }
    }

    /// A 4-point pixel sparkle, `arm` cells long each way.
    private func drawSparkle(at centre: CGPoint, arm: Int, ctx: CGContext) {
        let s = 6.0
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        for d in -arm...arm {
            ctx.fill(CGRect(x: centre.x + Double(d) * s, y: centre.y, width: s, height: s))
            ctx.fill(CGRect(x: centre.x, y: centre.y + Double(d) * s, width: s, height: s))
        }
    }
}
