import SwiftUI

/// A pixel-art image written as text, one character per pixel. See `Palette` for the characters.
struct Sprite {
    let rows: [[Character]]

    init(_ art: String) {
        rows = art.split(separator: "\n").map { Array($0) }
        assert(Set(rows.map(\.count)).count == 1, "Every row of a sprite must be the same width")
    }

    var width: Int { rows.first?.count ?? 0 }
    var height: Int { rows.count }

    func pixel(x: Int, y: Int) -> Character? {
        guard rows.indices.contains(y), rows[y].indices.contains(x) else { return nil }
        return rows[y][x]
    }
}

/// The colour for each sprite character. Any character not listed, such as ".", is transparent.
enum Palette {
    static let colours: [Character: Color] = [
        "K": rgb(84, 48, 23),  // outline
        "O": rgb(245, 158, 69),  // orange fur
        "D": rgb(205, 112, 40),  // dark stripes
        "L": rgb(255, 230, 190),  // cream muzzle, chest and paws
        "P": rgb(250, 168, 178),  // pink ears and nose
        "R": rgb(226, 62, 72),  // red heart
        "W": .white,
        "B": .black,
    ]

    private static func rgb(_ red: Double, _ green: Double, _ blue: Double) -> Color {
        Color(red: red / 255, green: green / 255, blue: blue / 255)
    }
}

extension GraphicsContext {
    /// Draws a sprite with its top-left corner at grid position (x, y). Each pixel is `scale` points square.
    /// `flipped` mirrors it left to right.
    func draw(_ sprite: Sprite, x: Int, y: Int, scale: CGFloat, flipped: Bool = false) {
        for (row, line) in sprite.rows.enumerated() {
            for (column, character) in line.enumerated() {
                guard let colour = Palette.colours[character] else { continue }
                let rect = CGRect(
                    x: CGFloat(x + (flipped ? sprite.width - 1 - column : column)) * scale,
                    y: CGFloat(y + row) * scale,
                    width: scale,
                    height: scale
                )
                fill(Path(rect), with: .color(colour))
            }
        }
    }
}
