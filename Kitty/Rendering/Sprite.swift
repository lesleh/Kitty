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
/// Fur shades lean yellow in the light and red in the shade, which reads warmer than plain darkening.
enum Palette {
    static let colours: [Character: Color] = [
        "X": rgb(59, 31, 43),  // outline
        "S": rgb(122, 59, 46),  // soft inner line, deepest fur shadow
        "M": rgb(200, 98, 47),  // fur shadow
        "T": rgb(200, 98, 47),  // tabby stripes
        "J": rgb(104, 100, 124),  // black cat: sheen
        "K": rgb(70, 58, 60),  // black cat: fur, a rusty black
        "L": rgb(42, 37, 44),  // black cat: shadow
        "U": rgb(36, 31, 38),  // black cat: ghost stripes
        "O": rgb(238, 140, 58),  // fur
        "H": rgb(251, 182, 98),  // fur highlight
        "h": rgb(250, 196, 132),  // pale ginger highlight
        "o": rgb(241, 158, 84),  // pale ginger
        "n": rgb(209, 116, 54),  // pale ginger shadow and stripes
        "E": rgb(118, 110, 128),  // black fur highlight
        "D": rgb(80, 74, 88),  // black fur
        "F": rgb(54, 49, 62),  // black fur shadow
        "C": rgb(255, 243, 226),  // cream muzzle, chest and paws
        "c": rgb(235, 205, 181),  // cream shadow
        "P": rgb(247, 161, 176),  // pink ears and nose
        "p": rgb(217, 102, 126),  // pink shadow
        "m": rgb(107, 46, 54),  // mouth
        "G": rgb(143, 209, 106),  // iris
        "g": rgb(78, 154, 74),  // iris shadow
        "k": rgb(26, 19, 38),  // pupil
        "W": .white,  // eye glint and claws
        "w": Color.white.opacity(0.6),  // motion blur behind a swat
        "R": rgb(240, 80, 106),  // heart
        "r": rgb(184, 50, 90),  // heart shadow
        "Z": rgb(157, 180, 240),  // sleep Z
        "z": rgb(94, 114, 196),  // sleep Z shadow
        "_": Color.black.opacity(0.22),  // ground shadow
    ]

    private static func rgb(_ red: Double, _ green: Double, _ blue: Double) -> Color {
        Color(red: red / 255, green: green / 255, blue: blue / 255)
    }
}

extension GraphicsContext {
    /// Draws a sprite with its top-left corner at grid position (x, y). Each pixel is `scale` points square.
    /// `flipped` mirrors it left to right. `groundOffset` moves the ground shadow ("_") down by that
    /// many pixels, so it stays on the ground while the rest of the sprite is drawn higher up.
    func draw(_ sprite: Sprite, x: Int, y: Int, scale: CGFloat, flipped: Bool = false, groundOffset: Int = 0) {
        for (row, line) in sprite.rows.enumerated() {
            for (column, character) in line.enumerated() {
                guard let colour = Palette.colours[character] else { continue }
                let rect = CGRect(
                    x: CGFloat(x + (flipped ? sprite.width - 1 - column : column)) * scale,
                    y: CGFloat(y + row + (character == "_" ? groundOffset : 0)) * scale,
                    width: scale,
                    height: scale
                )
                fill(Path(rect), with: .color(colour))
            }
        }
    }
}
