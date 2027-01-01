// The cat: its coats, poses, shadows and effects, and drawing it as the app's PoseRenderer does.

import CoreGraphics
import Foundation

/// Whether Benjie and Hazel, the ginger and calico cats, look as they did before they were redrawn on 28 December 2026.
/// lib.sh sets it for the videos made before then, so they can be made again as they were posted. Benjie got a new body
/// a day later, and Hazel on 1 January 2027, and nothing keeps the ones in between.
let usesOldCats = ProcessInfo.processInfo.environment["OLD_CATS"] == "1"
let oldCats = repo.appendingPathComponent("tools/video/old-cats")

/// Whether an image is one of Benjie's or Hazel's own.
func isRedrawn(_ name: String) -> Bool { name.hasPrefix("cat-ginger-") || name.hasPrefix("cat-calico-") }

enum Coat: String {
    case ginger, calico, black, sphynx
    case brownTabby = "brown-tabby"

    /// This coat's own version of an eye or mouth image, such as "eyes-hunting", where the art has one,
    /// or else the shared one, as CatArt.swift picks them.
    func face(_ name: String) -> String {
        let own = "cat-\(rawValue)-\(name)"
        let image =
            usesOldCats && isRedrawn(own)
            ? oldCats.appendingPathComponent("\(own).png")
            : repo.appendingPathComponent("Kitty/Assets.xcassets/Cat/\(own).imageset")
        return FileManager.default.fileExists(atPath: image.path) ? own : "cat-\(name)"
    }

    /// Where this coat's parts go.
    var layout: CatLayout {
        if usesOldCats { return CatLayout() }
        switch self {
        case .ginger: return .benjie
        case .calico: return .hazel
        case .black, .brownTabby, .sphynx: return CatLayout()
        }
    }
}

enum Eyes {
    case gaze(Int, Int)
    case named(String)
}

/// Animations whose body sprites have their own eyes, so an eyes layer on them would draw a second pair. A cat can have
/// more, in its layout.
let animationsWithEyes: Set<String> = [
    "crouch", "walk", "swat-left", "swat-right", "leap", "groom", "sleep", "stretch", "pounce", "run",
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

/// The size of a cat's frames and where its parts go, in sprite pixels, from CatArt.swift.
struct CatLayout {
    var width = 32
    var height = 32
    /// Where the eye image goes: twice where it is 1 eye, once where it is both.
    var eyesAt = [(9, 10), (18, 10)]
    var mouthAt = (13, 15)
    /// How far the middle of its eyes is above the ground.
    var eyeHeight = 19
    /// Empty rows above its head when it sits, which only taller poses need.
    var headroom = 0
    /// How many frames its walk and run have.
    var walkFrames = 4
    var runFrames = 2
    /// The animations whose sprites have their own eyes.
    var withEyes = animationsWithEyes
    /// The columns of each animation's bottom row that get a ground shadow.
    var shadows: [String: Range<Int>] = [
        "sit": 6..<30, "swat-left": 6..<30, "swat-right": 6..<30, "groom": 6..<30, "knead": 6..<30,
        "crouch": 6..<30, "sleep": 2..<31, "walk": 3..<27, "stretch": 3..<29, "leap": 3..<29,
    ]
    /// Effects by name, placed on the app's window grid: 10 rows above the frame.
    var effects: [String: [(String, Int, Int)]] = [
        "heart": [("cat-effect-heart-0", 13, 2)],
        "purr": [("cat-effect-purr-0", 22, 5)],
        "sleep": [("cat-effect-sleep-0", 15, 13), ("cat-effect-sleep-1", 20, 5)],
    ]

    static let benjie: CatLayout = {
        let facing = 22..<48
        let running = 14..<45
        return CatLayout(
            width: 56, height: 42, eyesAt: [(20, 19)], mouthAt: (20, 23), eyeHeight: 18, headroom: 10, walkFrames: 8,
            runFrames: 6, withEyes: animationsWithEyes.union(["dangle", "fall"]),
            shadows: [
                "sit": facing, "swat-left": facing, "swat-right": facing, "groom": facing, "knead": facing,
                "crouch": facing, "sleep": 11..<47, "walk": 14..<42, "stretch": 11..<46, "leap": running,
                "pounce": running, "run": running,
            ],
            effects: [
                "heart": [("cat-effect-heart-0", 24, 11)],
                "purr": [("cat-effect-purr-0", 36, 17)],
                "sleep": [("cat-effect-sleep-0", 25, 24), ("cat-effect-sleep-1", 31, 15)],
            ])
    }()

    static let hazel: CatLayout = {
        let facing = 24..<51
        let running = 14..<50
        return CatLayout(
            width: 60, height: 46, eyesAt: [(22, 19)], mouthAt: (22, 23), eyeHeight: 22, headroom: 10, walkFrames: 8,
            runFrames: 6, withEyes: animationsWithEyes.union(["dangle", "fall"]),
            shadows: [
                "sit": facing, "swat-left": facing, "swat-right": facing, "groom": facing, "knead": facing,
                "crouch": facing, "sleep": 11..<49, "walk": 15..<48, "stretch": 11..<52, "leap": running,
                "pounce": 13..<50, "run": running,
            ],
            effects: [
                "heart": [("cat-effect-heart-0", 26, 11)],
                "purr": [("cat-effect-purr-0", 38, 17)],
                "sleep": [("cat-effect-sleep-0", 25, 27), ("cat-effect-sleep-1", 31, 18)],
            ])
    }()
}

/// Where the cat looks, as the app decides it: wide pupils when the cursor is close, else towards it.
func eyes(lookingAt cursor: CGPoint?, catX: Double, coat: Coat = .ginger) -> Eyes {
    guard let cursor else { return .gaze(0, 0) }
    let dx = cursor.x - (catX + faceOffset.x)
    let dy = cursor.y - (ground - Double(coat.layout.eyeHeight) * spritePixel)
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

/// A cat, drawn as the app's PoseRenderer draws it. `catX` is the left edge of a 32-pixel frame around it, so a cat
/// with wider frames, such as Benjie or Hazel, has the same middle as the others.
/// A mystery cat is drawn as a dark shape, with its eyes and, unless `questionMark` is false, a question mark
/// over its head.
func drawCat(
    coat: Coat, catX: Double, pose: Pose, effectScale: Double = 1, mystery: Bool = false, questionMark: Bool = true,
    t: Double, ctx: CGContext
) {
    let p = spritePixel
    let layout = coat.layout
    let frameTop = ground - Double(layout.height) * p
    let frameLeft = catX - Double(layout.width - 32) / 2 * p
    let x = frameLeft + Double(pose.offsetX) * p
    ctx.interpolationQuality = .none

    if let shadow = layout.shadows[pose.animation] {
        let left = pose.flipped ? layout.width - shadow.upperBound : shadow.lowerBound
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
        ctx.fill(CGRect(x: x + Double(left) * p, y: ground - p, width: Double(shadow.count) * p, height: p))
    }

    let y = frameTop - pose.lift * p
    let body = pose.sprite ?? "cat-\(coat.rawValue)-\(pose.animation)-\(pose.frame)"
    // A video's own sprite can be another size. It stands on the same spot.
    let bodySize =
        usesOldCats ? CGSize(width: 32, height: 32) : CGSize(width: sprite(body).width, height: sprite(body).height)
    let bodyX = x + (Double(layout.width) - bodySize.width) / 2 * p
    let bodyY = y + (Double(layout.height) - bodySize.height) * p
    if mystery {
        ctx.saveGState()
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        drawSprite(body, x: bodyX, y: bodyY, flipped: pose.flipped, ctx: ctx)
        ctx.setBlendMode(.sourceAtop)
        ctx.setFillColor(CGColor(srgbRed: 0.1, green: 0.1, blue: 0.16, alpha: 1))
        ctx.fill(CGRect(x: bodyX, y: bodyY, width: bodySize.width * p, height: bodySize.height * p))
        ctx.endTransparencyLayer()
        ctx.restoreGState()
        let bob = (sin(t * 5) * 1.2).rounded() * p
        for (row, line) in questionMarkPixels.enumerated() where questionMark {
            for (column, pixel) in line.enumerated() where pixel == "#" {
                let square = CGRect(
                    x: catX + (13.5 + Double(column)) * p,
                    y: frameTop + Double(layout.headroom - 9 + row) * p + bob, width: p, height: p)
                ctx.setFillColor(CGColor(gray: 0, alpha: 0.5))
                ctx.fill(square.offsetBy(dx: p / 2, dy: p / 2))
                ctx.setFillColor(CGColor(gray: 1, alpha: 1))
                ctx.fill(square)
            }
        }
    } else {
        drawSprite(body, x: bodyX, y: bodyY, flipped: pose.flipped, ctx: ctx)
    }

    if let eyes = pose.eyes, !layout.withEyes.contains(pose.animation) {
        let name =
            switch eyes {
            case .named(let name): coat.face("eyes-\(name)")
            case .gaze(let gx, let gy):
                coat.face("eyes-open-\(["left", "middle", "right"][gx + 1])-\(["up", "middle", "down"][gy + 1])")
            }
        for (eyeX, eyeY) in layout.eyesAt {
            drawSprite(name, x: x + Double(eyeX) * p, y: y + Double(eyeY) * p, ctx: ctx)
        }
    }
    if let mouth = pose.mouth, !mystery {
        drawSprite(coat.face("mouth-\(mouth)"), x: x + Double(layout.mouthAt.0) * p, y: y + Double(layout.mouthAt.1) * p,
            ctx: ctx)
    }
    let windowTop = frameTop - 10 * p
    for effect in pose.effects {
        for (name, ex, ey) in layout.effects[effect] ?? [] {
            drawSprite(
                name, x: frameLeft + Double(ex) * p, y: windowTop + Double(ey - pose.effectsRise) * p,
                scale: effectScale, ctx: ctx)
        }
    }
}
