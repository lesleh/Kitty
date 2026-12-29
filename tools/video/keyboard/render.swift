// Draws the cat onto the keys of a frame: graded for the room's light, on a flat card that faces the way the screen
// does, with a shadow thrown forward by the screen's light and a darker line where the feet touch the keys.

import Foundation

/// Sprite pixels are drawn this many frame pixels wide before warping, so the warp keeps their edges hard.
let upscale = 16

/// The cat's look, chosen on the command line.
struct Look {
    var coat = "ginger"
    /// An animation, such as "sit", whose frames play in turn, or one frame, such as "sit-0".
    var pose = "sit-0"
    /// "open", "happy", "closed", "none", or "auto", which draws open eyes on poses that have none.
    var eyes = "auto"
    /// Where the middle of the feet stand, in key units. The default is between G and H, a little up.
    var at = (u: 6.75, v: 2.6)
    /// Height of 32 sprite pixels, in key units. The app draws it about 1.35 keys tall on screen.
    var size = 2.6
    var lift = 0.0
    /// How far back the screen leans from upright, in degrees.
    var tilt = 19.0
    var facing = Facing.screen
    /// Sprite frames a second, for an animation.
    var spriteFPS = 3.0
    /// A timed sequence from the app, played instead of `pose` in a video.
    var act: Act?
}

// MARK: - Sprites

/// The eyes the app draws on the poses drawn without any.
let eyesByPose = ["sit": "open", "knead": "happy", "fall": "scared", "dangle": "fed-up"]

/// Where a coat's face and heart go on its frames, in sprite pixels, from CatArt.swift.
struct FaceLayout {
    /// Where the eye image goes: twice where it is 1 eye, once where it is both.
    var eyesAt = [(9, 10), (18, 10)]
    var mouthAt = (13, 15)
    /// Measured from the top of the effects rows.
    var heartAt = (13, 2)
    /// Poses in `eyesByPose` that this coat has eyes on already.
    var drawnEyes: Set<String> = []

    static func of(_ coat: String) -> FaceLayout {
        switch coat {
        case "ginger":
            FaceLayout(eyesAt: [(20, 19)], mouthAt: (20, 23), heartAt: (24, 11), drawnEyes: ["dangle", "fall"])
        case "calico": FaceLayout(eyesAt: [(16, 8)], mouthAt: (21, 15), heartAt: (21, 3))
        default: FaceLayout()
        }
    }
}

/// A square picture with `sprite` in the middle of its bottom edge. Benjie's and Hazel's frames are wider than they are tall, and
/// the card a sprite is drawn on is square.
func squared(_ sprite: Picture) -> Picture {
    let side = max(sprite.width, sprite.height)
    guard sprite.width != sprite.height else { return sprite }
    var out = Picture(width: side, height: side, channels: 4)
    stamp(sprite, on: &out, x: (side - sprite.width) / 2, y: side - sprite.height)
    return out
}

/// Draws `piece` over `sprite` with its top-left at (x, y).
func stamp(_ piece: Picture, on sprite: inout Picture, x ox: Int, y oy: Int) {
    for y in 0..<piece.height {
        for x in 0..<piece.width {
            let s = piece.index(x, y)
            let a = piece.data[s + 3]
            guard a > 0, (0..<sprite.width).contains(ox + x), (0..<sprite.height).contains(oy + y) else { continue }
            let d = sprite.index(ox + x, oy + y)
            for c in 0..<3 { sprite.data[d + c] = piece.data[s + c] * a + sprite.data[d + c] * (1 - a) }
            sprite.data[d + 3] = a + sprite.data[d + 3] * (1 - a)
        }
    }
}

func catSprite(
    repo: String, coat: String, frame: String, eyes: String, mouth: String? = nil, flipped: Bool = false
) -> Picture {
    func art(_ name: String) -> Picture? {
        Picture.load("\(repo)/Kitty/Assets.xcassets/Cat/\(name).imageset/\(name).png", channels: 4)
    }
    guard var sprite = art("cat-\(coat)-\(frame)") else { fail("No sprite cat-\(coat)-\(frame)") }
    let family = String(frame.split(separator: "-").dropLast().joined(separator: "-"))
    let wanted = eyes == "auto" ? eyesByPose[family] ?? "none" : eyes
    let layout = FaceLayout.of(coat)
    if wanted != "none", !layout.drawnEyes.contains(family) {
        let name = wanted == "open" ? "eyes-open-middle-middle" : "eyes-\(wanted)"
        guard let eye = art("cat-\(coat)-\(name)") ?? art("cat-\(name)") else { fail("No eyes cat-\(name)") }
        for (ex, ey) in layout.eyesAt { stamp(eye, on: &sprite, x: ex, y: ey) }
    }
    if let mouth {
        let name = "mouth-\(mouth)"
        guard let piece = art("cat-\(coat)-\(name)") ?? art("cat-\(name)") else { fail("No mouth cat-\(name)") }
        stamp(piece, on: &sprite, x: layout.mouthAt.0, y: layout.mouthAt.1)
    }
    sprite = squared(sprite)
    guard flipped else { return sprite }
    var out = sprite
    for y in 0..<sprite.height {
        for x in 0..<sprite.width {
            for c in 0..<4 { out.data[out.index(x, y) + c] = sprite.data[sprite.index(sprite.width - 1 - x, y) + c] }
        }
    }
    return out
}

/// The frames of `pose`: every frame of an animation, or just the one named.
func poseFrames(repo: String, look: Look) -> [Picture] {
    let base = "\(repo)/Kitty/Assets.xcassets/Cat/cat-\(look.coat)-"
    if look.pose.last?.isNumber == true {
        return [catSprite(repo: repo, coat: look.coat, frame: look.pose, eyes: look.eyes)]
    }
    var frames: [Picture] = []
    while FileManager.default.fileExists(atPath: "\(base)\(look.pose)-\(frames.count).imageset") {
        frames.append(catSprite(repo: repo, coat: look.coat, frame: "\(look.pose)-\(frames.count)", eyes: look.eyes))
    }
    guard !frames.isEmpty else { fail("No frames for pose \(look.pose)") }
    return frames
}

/// The row under a sprite's lowest drawn pixel.
func footRow(_ sprite: Picture) -> Int {
    for y in stride(from: sprite.height - 1, through: 0, by: -1) {
        for x in 0..<sprite.width where sprite.data[sprite.index(x, y) + 3] > 0 { return y + 1 }
    }
    return sprite.height
}

func enlarged(_ sprite: Picture) -> Picture {
    var out = Picture(width: sprite.width * upscale, height: sprite.height * upscale, channels: 4)
    for y in 0..<out.height {
        for x in 0..<out.width {
            let s = sprite.index(x / upscale, y / upscale)
            let d = out.index(x, y)
            for c in 0..<4 { out.data[d + c] = sprite.data[s + c] }
        }
    }
    return out
}

func alphaOf(_ p: Picture) -> Picture {
    var out = Picture(width: p.width, height: p.height, channels: 1)
    for i in 0..<(p.width * p.height) { out.data[i] = p.data[i * 4 + 3] }
    return out
}

// MARK: - Light

/// The bottom of the screen, where its light is read: from 0.6 to 2.4 keys up from the hinge, which is about 1.5
/// keys behind the function row, as 4 corners in the frame.
func screenBand(pose: Pose, tilt: Double) -> [(Double, Double)] {
    let t = tilt * .pi / 180
    let up = plus(scaled(pose.up, cos(t)), scaled(pose.toward, -sin(t)))
    return [(1.0, 2.4), (13.0, 2.4), (13.0, 0.6), (1.0, 0.6)].map {
        pose.lens.project(plus(pose.point($0.0, -1.5), scaled(up, $0.1)))
    }
}

/// The room's light, read from a frame: how bright and what colour the keys around the cat are, and the colour
/// of the screen behind them.
struct Light {
    /// What the sprite's colours are multiplied by.
    var gain: [Float]
    var rim: [Float]
    var rimStrength: Float

    /// The keys' share of the light they get: chosen so the first photo's keys give the grade picked by eye.
    static let keyAlbedo: Float = 0.29

    static func read(_ frame: Picture, pose: Pose, look: Look) -> Light {
        var keys: [(Float, [Float])] = []
        for v in stride(from: look.at.v - 1.1, through: look.at.v + 1.1, by: 0.05) {
            for u in stride(from: look.at.u - 1.6, through: look.at.u + 1.6, by: 0.05) {
                let p = pose.project(u, v)
                guard let c = frame.sample(p.0, p.1) else { continue }
                keys.append((0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2], c))
            }
        }
        // The middle of the key tops: not the gaps, not the lit labels.
        keys.sort { $0.0 < $1.0 }
        var gain: [Float] = [0.74, 0.64, 0.56]
        if keys.count > 100 {
            let middle = keys[(keys.count * 3 / 10)..<(keys.count * 6 / 10)]
            gain = (0..<3).map { c in
                min(1.1, middle.reduce(0) { $0 + $1.1[c] } / Float(middle.count) / keyAlbedo)
            }
        }
        // The bottom of the screen, nearest the cat, whose light reaches it most.
        var screen: [[Float]] = []
        let band = screenBand(pose: pose, tilt: look.tilt)
        let toFrame = homography([(0, 0), (1, 0), (1, 1), (0, 1)], band)
        for b in stride(from: 0.0, through: 1, by: 0.02) {
            for a in stride(from: 0.0, through: 1, by: 0.01) {
                let p = apply(toFrame, (a, b))
                if let c = frame.sample(p.0, p.1) { screen.append(c) }
            }
        }
        var rim: [Float] = [1, 0.47, 0.95]
        var strength: Float = 0.38
        if screen.count > 100 {
            let mean = (0..<3).map { c in screen.reduce(0) { $0 + $1[c] } / Float(screen.count) }
            let top = max(mean.max()!, 1e-3)
            // Toward white, as the screen's light mixes with the room's.
            rim = mean.map { 0.75 * $0 / top + 0.25 }
            let luma = 0.2126 * mean[0] + 0.7152 * mean[1] + 0.0722 * mean[2]
            strength = 0.38 * min(1.2, max(0.4, luma / 0.25))
        }
        return Light(gain: gain, rim: rim, rimStrength: strength)
    }
}

/// The enlarged sprite in the room's light: dimmer and tinted like the keys, darker towards the feet, with the
/// screen's colour on its top edges.
func graded(_ big: Picture, _ light: Light) -> Picture {
    let w = big.width
    let h = big.height
    let alpha = alphaOf(big)
    let spread = alpha.gaussian(12)
    var rim = Picture(width: w, height: h, channels: 1)
    let drop = upscale * 2
    for y in 0..<h {
        let fade = Float(max(0, 1 - Double(y) / (0.75 * Double(h))))
        for x in 0..<w {
            let above = y - drop >= 0 ? spread.data[(y - drop) * w + x] : 0
            rim.data[y * w + x] = alpha.data[y * w + x] * (1 - above) * fade
        }
    }
    rim = rim.gaussian(4)
    var out = big
    for y in 0..<h {
        let shade = Float(1 - 0.2 * Double(y) / Double(h))
        for x in 0..<w {
            let i = out.index(x, y)
            let r = min(1, rim.data[y * w + x] / 0.7) * light.rimStrength
            var c = (0..<3).map { k -> Float in
                let base = big.data[i + k] * light.gain[k] * shade
                return 1 - (1 - base) * (1 - r * light.rim[k])
            }
            // A little more colour, so the cat stays as bright an orange as on screen.
            let luma = 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
            c = c.map { max(0, min(1, luma + ($0 - luma) * 1.12)) }
            for k in 0..<3 { out.data[i + k] = c[k] }
        }
    }
    return out
}

// MARK: - Drawing

func smoothstep(_ a: Double, _ b: Double, _ x: Double) -> Double {
    let t = max(0, min(1, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)
}

/// The box round 4 points, inside the frame.
func bounds(_ points: [(Double, Double)], _ frame: Picture, margin: Double) -> (Int, Int, Int, Int)? {
    let x0 = max(0, Int(points.map(\.0).min()! - margin))
    let x1 = min(frame.width - 1, Int(points.map(\.0).max()! + margin))
    let y0 = max(0, Int(points.map(\.1).min()! - margin))
    let y1 = min(frame.height - 1, Int(points.map(\.1).max()! + margin))
    return x0 <= x1 && y0 <= y1 ? (x0, y0, x1, y1) : nil
}

/// A cheap repeatable noise, -1 to 1, for grain.
func grain(_ x: Int, _ y: Int, _ seed: Int) -> Float {
    var n = UInt32(truncatingIfNeeded: x &* 374_761_393 &+ y &* 668_265_263 &+ seed &* 2_147_483_647)
    n = (n ^ (n >> 13)) &* 1_274_126_177
    n ^= n >> 16
    return Float(n & 0xFFFF) / 32767.5 - 1
}

/// What is drawn for one sprite frame, made once.
struct Prepared {
    let sprite: Picture
    let shadow: Picture
    let foot: Int
}

/// `foot` overrides the row the sprite stands on, for something that floats, such as the heart.
func prepare(_ sprite: Picture, _ light: Light, foot: Int? = nil) -> Prepared {
    let big = enlarged(sprite)
    return Prepared(
        sprite: graded(big, light), shadow: alphaOf(big).gaussian(0.7 * Double(upscale)),
        foot: foot ?? footRow(sprite))
}

/// Draws the cat into `frame`, blurred by `blur` pixels to match the camera. Without `shadows`, only the sprite.
func draw(
    _ prepared: Prepared, into frame: inout Picture, pose: Pose, look: Look, seed: Int, blur: Double = 0,
    shadows: Bool = true
) {
    let size = prepared.sprite.width / upscale
    let card = Card(
        pose: pose, at: look.at, height: look.size * Double(size) / 32, spriteSize: size, footRow: Double(prepared.foot),
        lift: look.lift, tilt: look.tilt, facing: look.facing)
    let n = Double(size)

    if shadows { drawShadows(prepared, into: &frame, pose: pose, look: look, card: card) }

    // The cat, sampled 9 times a pixel so its edges are as soft as the photo's, on a layer of its own so it can
    // be blurred like the camera blurred the keys.
    let map = card.spriteToFrame
    let corners = [(0.0, 0.0), (n, 0), (n, n), (0, n)].map { apply(map, $0) }
    guard let (x0, y0, x1, y1) = bounds(corners, frame, margin: 2 + ceil(blur * 3)) else { return }
    let back = inverse(map)
    let offsets: [Double] = [-0.33, 0, 0.33]
    // Premultiplied colour and coverage.
    var layer = Picture(width: x1 - x0 + 1, height: y1 - y0 + 1, channels: 4)
    for y in y0...y1 {
        for x in x0...x1 {
            var sum = SIMD4<Float>(repeating: 0)
            for oy in offsets {
                for ox in offsets {
                    let p = apply(back, (Double(x) + 0.5 + ox, Double(y) + 0.5 + oy))
                    let sx = p.0 * Double(upscale) - 0.5
                    let sy = p.1 * Double(upscale) - 0.5
                    guard let c = prepared.sprite.rgba(sx, sy) else { continue }
                    sum += SIMD4(c.x * c.w, c.y * c.w, c.z * c.w, c.w)
                }
            }
            guard sum.w > 0 else { continue }
            let noise = grain(x, y, seed) * 0.022 * sum.w
            let i = layer.index(x - x0, y - y0)
            layer.data[i] = (sum.x + noise) / 9
            layer.data[i + 1] = (sum.y + noise) / 9
            layer.data[i + 2] = (sum.z + noise) / 9
            layer.data[i + 3] = sum.w / 9
        }
    }
    layer = layer.smoothed(blur)
    for y in y0...y1 {
        for x in x0...x1 {
            let l = layer.index(x - x0, y - y0)
            let a = layer.data[l + 3]
            guard a > 0.002 else { continue }
            let i = frame.index(x, y)
            for k in 0..<3 { frame.data[i + k] = layer.data[l + k] + frame.data[i + k] * (1 - a) }
        }
    }
}

/// The shadow the screen's light throws forward onto the keys, soft darkness under the body, and a tight line
/// where the feet meet the keys.
func drawShadows(_ prepared: Prepared, into frame: inout Picture, pose: Pose, look: Look, card: Card) {
    let s = look.size / 2.6
    let n = Double(prepared.sprite.width / upscale)

    // Where the labels light themselves, shadows leave them be.
    func keep(_ x: Int, _ y: Int) -> Float { Float(1 - smoothstep(0.40, 0.65, Double(frame.luma(x, y)))) }
    func darken(_ x: Int, _ y: Int, _ amount: Float) {
        let a = amount * keep(x, y)
        guard a > 0 else { return }
        let i = frame.index(x, y)
        for c in 0..<3 { frame.data[i + c] *= 1 - a }
    }

    let shadowMap = card.shadowToFrame(forward: 0.55, sideways: 0.12)
    let shadowCorners = [(0.0, 0.0), (n, 0), (n, n), (0, n)].map { apply(shadowMap, $0) }
    if let (x0, y0, x1, y1) = bounds(shadowCorners, frame, margin: 20) {
        let back = inverse(shadowMap)
        let opacity: Float = look.lift > 0 ? 0.4 : 0.45
        for y in y0...y1 {
            for x in x0...x1 {
                let p = apply(back, (Double(x) + 0.5, Double(y) + 0.5))
                guard let a = prepared.shadow.value(p.0 * Double(upscale), p.1 * Double(upscale)) else { continue }
                darken(x, y, a * opacity)
            }
        }
    }

    // Soft darkness under the body, and a tight line where the feet meet the keys.
    let toKeys = inverse(pose.keysToFrame)
    let under = pose.keys(card.point(n / 2, Double(prepared.foot) - 6))
    let feet = pose.keys(card.point(n / 2, Double(prepared.foot)))
    let ground = feet.z < 0.05
    let reach = [(-1.4, -0.6), (1.4, -0.6), (1.4, 0.8), (-1.4, 0.8)].map {
        pose.project(under.u + $0.0 * s * (1 + look.lift), under.v + $0.1 * s * (1 + look.lift))
    }
    if let (x0, y0, x1, y1) = bounds(reach, frame, margin: 4) {
        let spread = 1 + look.lift
        for y in y0...y1 {
            for x in x0...x1 {
                let k = apply(toKeys, (Double(x) + 0.5, Double(y) + 0.5))
                let du = (k.0 - under.u) / (0.82 * s * spread)
                let dv = (k.1 - under.v - 0.07 * s) / (0.19 * s * spread)
                var a = (1 - smoothstep(0.45, 1.35, hypot(du, dv))) * (ground ? 0.7 : 0.6 / spread)
                if ground {
                    let cu = (k.0 - feet.u) / (0.86 * s)
                    let cv = (k.1 - feet.v - 0.02 * s) / (0.065 * s)
                    a = 1 - (1 - a) * (1 - 0.8 * (1 - smoothstep(0.6, 1.3, hypot(cu, cv))))
                }
                darken(x, y, Float(a))
            }
        }
    }
}
