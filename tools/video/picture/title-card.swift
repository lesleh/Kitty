// A silent film's title card: cream lettering on near black, in a double Art Deco border with stepped corners and a small
// paw print. It is drawn in greys and creams, and the film's sepia and dirt go over it like any other shot.

import AppKit

enum TitleCard {
    static let ink = NSColor(red: 0.05, green: 0.035, blue: 0.025, alpha: 1)
    static let cream = NSColor(red: 0.96, green: 0.90, blue: 0.78, alpha: 1)

    /// A rectangle whose corners step in twice, `step` at a time.
    static func stepped(_ r: CGRect, step s: CGFloat) -> CGPath {
        // One corner's points, from the edge along x to the edge along y, as offsets into the rectangle.
        let corner = [(2 * s, 0), (2 * s, s), (s, s), (s, 2 * s), (0, 2 * s)]
        let path = CGMutablePath()
        var points: [CGPoint] = []
        points += corner.reversed().map { CGPoint(x: r.minX + $0.0, y: r.minY + $0.1) }
        points += corner.map { CGPoint(x: r.maxX - $0.0, y: r.minY + $0.1) }
        points += corner.reversed().map { CGPoint(x: r.maxX - $0.0, y: r.maxY - $0.1) }
        points += corner.map { CGPoint(x: r.minX + $0.0, y: r.maxY - $0.1) }
        path.addLines(between: points)
        path.closeSubpath()
        return path
    }

    /// Lines of text, with the words between asterisks in italics.
    static func text(_ lines: [String], size: CGFloat) -> [NSAttributedString] {
        let roman = NSFont(name: "Baskerville-SemiBold", size: size) ?? .boldSystemFont(ofSize: size)
        let italic = NSFont(name: "Baskerville-SemiBoldItalic", size: size) ?? roman
        return lines.map { line in
            let whole = NSMutableAttributedString()
            for (i, part) in line.components(separatedBy: "*").enumerated() {
                whole.append(
                    NSAttributedString(
                        string: part, attributes: [.font: i % 2 == 1 ? italic : roman, .foregroundColor: cream]))
            }
            return whole
        }
    }

    /// Draws a card filling `frame`, in a context whose y axis points up.
    static func draw(_ lines: [String], in frame: CGRect, size: CGFloat = 104, ctx: CGContext) {
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.setFillColor(ink.cgColor)
        ctx.fill(frame)

        ctx.setStrokeColor(cream.cgColor)
        ctx.setLineJoin(.miter)
        for (inset, width, step) in [(44.0, 7.0, 26.0), (62.0, 2.5, 26.0)] {
            ctx.setLineWidth(width)
            ctx.addPath(stepped(frame.insetBy(dx: inset, dy: inset), step: step))
            ctx.strokePath()
        }
        // 3 thin bars either side of the middle, top and bottom, and the paw between the bottom ones.
        let middle = frame.midX
        for (y, gap) in [(frame.maxY - 112, 0.0), (frame.minY + 112, 58.0)] {
            for (i, length) in [150.0, 100.0, 50.0].enumerated() {
                let offset = CGFloat(i - 1) * 10
                for side in [-1.0, 1.0] {
                    ctx.setLineWidth(3)
                    ctx.move(to: CGPoint(x: middle + side * gap, y: y + offset))
                    ctx.addLine(to: CGPoint(x: middle + side * (gap + length), y: y + offset))
                }
                ctx.strokePath()
            }
        }
        // The paw, in pixels like the cats.
        let paw = ["..#..#..", "..#..#..", "#......#", "#..##..#", "..####..", ".######.", ".##..##."]
        let px = 6.0
        ctx.setFillColor(cream.cgColor)
        for (row, line) in paw.enumerated() {
            for (column, c) in line.enumerated() where c == "#" {
                ctx.fill(
                    CGRect(
                        x: middle + (Double(column) - 4) * px, y: frame.minY + 112 + (2.5 - Double(row)) * px, width: px,
                        height: px))
            }
        }

        // The words, centred, a shade above the middle to leave room for the paw.
        let drawn = text(lines, size: size).map { CTLineCreateWithAttributedString($0) }
        let leading = size * 1.12
        var y = frame.midY + 8 + leading * CGFloat(drawn.count - 1) / 2 - size * 0.24
        for line in drawn {
            let width = CTLineGetTypographicBounds(line, nil, nil, nil)
            ctx.textPosition = CGPoint(x: middle - width / 2, y: y)
            CTLineDraw(line, ctx)
            y -= leading
        }
    }
}
