// The cat: its coats, poses, shadows and effects, and drawing it as the app's PoseRenderer does.

import CoreGraphics
import Foundation

enum Coat: String {
    case ginger, calico, black, sphynx
    case brownTabby = "brown-tabby"

    /// This coat's own version of an eye or mouth image, such as "eyes-hunting", where the art has one,
    /// or else the shared one, as CatArt.swift picks them.
    func face(_ name: String) -> String {
        let own = "cat-\(rawValue)-\(name)"
        let folder = repo.appendingPathComponent("Kitty/Assets.xcassets/Cat/\(own).imageset")
        return FileManager.default.fileExists(atPath: folder.path) ? own : "cat-\(name)"
    }
}

enum Eyes {
    case gaze(Int, Int)
    case named(String)
}

/// Animations whose body sprites have their own eyes, so an eyes layer on them would draw a second pair.
let animationsWithEyes: Set<String> = [
    "crouch", "walk", "swat-left", "swat-right", "leap", "groom", "sleep", "stretch",
]

/// One drawing of the cat, as the app's `Pose` describes it.
struct Pose {
    var animation = "sit"
    var frame = 0
    var flipped = false
    var eyes: Eyes? = nil
    var mouth: String? = nil
    var effects: [String] = []
    var effectsRise = 0
    var offsetX = 0
    /// Sprite pixels above the ground.
    var lift = 0.0
    /// A sprite to draw in place of the coat's own frame, such as a stage of the Sphynx clues.
    var sprite: String? = nil
}

/// The columns of each animation's bottom row that get a ground shadow, from CatArt.swift.
let shadows: [String: Range<Int>] = [
    "sit": 6..<30, "swat-left": 6..<30, "swat-right": 6..<30, "groom": 6..<30, "knead": 6..<30,
    "crouch": 6..<30, "sleep": 2..<31, "walk": 3..<27, "stretch": 3..<29, "leap": 3..<29,
]

/// Effects by name, placed on the app's window grid: 10 rows above the 32-pixel frame.
let effectPlaces: [String: [(String, Int, Int)]] = [
    "heart": [("cat-effect-heart-0", 13, 2)],
    "purr": [("cat-effect-purr-0", 22, 5)],
    "sleep": [("cat-effect-sleep-0", 15, 13), ("cat-effect-sleep-1", 20, 5)],
]

/// Where the cat looks, as the app decides it: wide pupils when the cursor is close, else towards it.
func eyes(lookingAt cursor: CGPoint?, catX: Double) -> Eyes {
    guard let cursor else { return .gaze(0, 0) }
    let dx = cursor.x - (catX + faceOffset.x)
    let dy = cursor.y - (ground + faceOffset.y)
    if hypot(dx, dy) < 150 { return .named("hunting") }
    func step(_ v: Double) -> Int { v > 40 ? 1 : v < -40 ? -1 : 0 }
    return .gaze(step(dx), step(dy))
}

let swatClip = ([0, 1, 2, 3, 4], [0.08, 0.13, 0.08, 0.15, 0.12])
/// The paw hits at the start of the swipe frame, this long into the swat.
let swatHitsAfter = 0.21
let swish = [1, 0, 2, 0]

/// A question mark in sprite pixels, for the mystery cat.
let questionMarkPixels = [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."]

/// A cat, drawn as the app's PoseRenderer draws it, with `catX` the left edge of its window.
/// A mystery cat is drawn as a dark shape, with its eyes and, unless `questionMark` is false, a question mark
/// over its head.
func drawCat(
    coat: Coat, catX: Double, pose: Pose, effectScale: Double = 1, mystery: Bool = false, questionMark: Bool = true,
    t: Double, ctx: CGContext
) {
    let p = spritePixel
    let frameTop = ground - 32 * p
    let x = catX + Double(pose.offsetX) * p
    ctx.interpolationQuality = .none

    if let shadow = shadows[pose.animation] {
        let left = pose.flipped ? 32 - shadow.upperBound : shadow.lowerBound
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
        ctx.fill(CGRect(x: x + Double(left) * p, y: frameTop + 31 * p, width: Double(shadow.count) * p, height: p))
    }

    let y = frameTop - pose.lift * p
    let body = pose.sprite ?? "cat-\(coat.rawValue)-\(pose.animation)-\(pose.frame)"
    if mystery {
        ctx.saveGState()
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        drawSprite(body, x: x, y: y, flipped: pose.flipped, ctx: ctx)
        ctx.setBlendMode(.sourceAtop)
        ctx.setFillColor(CGColor(srgbRed: 0.1, green: 0.1, blue: 0.16, alpha: 1))
        ctx.fill(CGRect(x: x, y: y, width: 32 * p, height: 32 * p))
        ctx.endTransparencyLayer()
        ctx.restoreGState()
        let bob = (sin(t * 5) * 1.2).rounded() * p
        for (row, line) in questionMarkPixels.enumerated() where questionMark {
            for (column, pixel) in line.enumerated() where pixel == "#" {
                let square = CGRect(
                    x: catX + (13.5 + Double(column)) * p, y: frameTop - 9 * p + Double(row) * p + bob, width: p,
                    height: p)
                ctx.setFillColor(CGColor(gray: 0, alpha: 0.5))
                ctx.fill(square.offsetBy(dx: p / 2, dy: p / 2))
                ctx.setFillColor(CGColor(gray: 1, alpha: 1))
                ctx.fill(square)
            }
        }
    } else {
        drawSprite(body, x: x, y: y, flipped: pose.flipped, ctx: ctx)
    }

    if let eyes = pose.eyes, !animationsWithEyes.contains(pose.animation) {
        let name =
            switch eyes {
            case .named(let name): coat.face("eyes-\(name)")
            case .gaze(let gx, let gy):
                coat.face("eyes-open-\(["left", "middle", "right"][gx + 1])-\(["up", "middle", "down"][gy + 1])")
            }
        for eyeX in [9.0, 18.0] { drawSprite(name, x: x + eyeX * p, y: y + 10 * p, ctx: ctx) }
    }
    if let mouth = pose.mouth, !mystery {
        drawSprite(coat.face("mouth-\(mouth)"), x: x + 13 * p, y: y + 15 * p, ctx: ctx)
    }
    let windowTop = frameTop - 10 * p
    for effect in pose.effects {
        for (name, ex, ey) in effectPlaces[effect] ?? [] {
            drawSprite(
                name, x: catX + Double(ex) * p, y: windowTop + Double(ey - pose.effectsRise) * p,
                scale: effectScale, ctx: ctx)
        }
    }
}
