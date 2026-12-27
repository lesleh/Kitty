// A shot: everything drawn in one frame, the camera that films it, and the layers drawn in it.

import CoreGraphics
import Foundation

struct Camera {
    var x: Double
    var zoom: Double
    /// Where the cat's feet sit on screen, in video pixels. Low by default, under the captions and effects.
    var feet = 1540.0
    /// Points of extra water allowed below the screenshot, so the cat can sit higher in the frame.
    var below = 0.0
    /// A height on the desktop, in points, to put in the middle of the frame instead of placing the feet.
    var middle: Double? = nil
}

/// The opening and ending put the cat higher, so the Dock shows above TikTok's caption and username.
let opening = Camera(x: home + faceOffset.x, zoom: 2.3, feet: 1350, below: 30)

/// How far back a layer is drawn. Layers at the same depth draw in the order they were added.
enum Depth {
    /// On the desktop behind the cats, in screen points, over the screenshot.
    case desktop
    /// Other cats, behind the main one.
    case cats
    /// On the desktop in front of the cats, in screen points.
    case front
    /// Click ripples, under the cursor.
    case clicks
    /// Over the whole frame, in video pixels, under the flash and the caption.
    case screen
}

/// Something drawn in a shot, other than the main cat and the cursor. A video can add its own kinds.
protocol Layer {
    var depth: Depth { get }
    /// Draws the layer in `shot`, `t` seconds into the video.
    func draw(in shot: Shot, t: Double, ctx: CGContext)
}

/// A video's own drawing, at a depth.
struct Drawing: Layer {
    let depth: Depth
    let body: (CGContext) -> Void
    func draw(in shot: Shot, t: Double, ctx: CGContext) { body(ctx) }
}

/// Another cat in the shot, for shots of the whole row.
struct RowCat: Layer {
    var coat: Coat
    var x: Double
    var pose: Pose
    var depth: Depth { .cats }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawCat(coat: coat, catX: x, pose: pose, t: t, ctx: ctx) }
}

/// Everything drawn in one frame.
struct Shot {
    var coat = Coat.ginger
    var catX = home
    var pose = Pose()
    var effectScale = 1.0
    /// The main cat is a dark shape with glowing eyes and a question mark: the next coat, still a secret.
    var mystery = false
    /// Whether a mystery cat has its question mark. Close up, it would run into the caption.
    var questionMark = true
    /// Whether the main cat is out of sight, such as before it arrives.
    var catHidden = false
    var cursor: CGPoint? = nil
    var cursorPress = 0.0
    var camera = Camera(x: home + faceOffset.x, zoom: 2.4)
    var shake = 0.0
    var flash = 0.0
    var night = 0.0
    /// How a filmed shot is shot, with depth of field and a grade, as film.swift draws it. Nil draws it flat.
    var look: Look? = nil
    /// Everything else, such as dust, confetti and a video's own drawing.
    var layers: [any Layer] = []

    mutating func add(_ layer: any Layer) { layers.append(layer) }
    /// Adds a video's own drawing at `depth`.
    mutating func draw(_ depth: Depth, _ body: @escaping (CGContext) -> Void) {
        add(Drawing(depth: depth, body: body))
    }
}

extension Camera {
    /// The height on the desktop, in points, in the middle of the frame, before `cameraView` keeps it on screen.
    var middleHeight: Double { middle ?? ground - (feet - height / 2) / (width / screen.width * zoom) }

    /// A camera `u` of the way from `a` to `b`, held at each end. Ease `u` before passing it. If only one of them is
    /// framed by its `middle`, both are blended by their middles, so there is no jump.
    static func blend(_ a: Camera, _ b: Camera, _ u: Double) -> Camera {
        let u = clamp01(u)
        let byMiddle = a.middle != nil || b.middle != nil
        return Camera(
            x: lerp(a.x, b.x, u), zoom: lerp(a.zoom, b.zoom, u), feet: lerp(a.feet, b.feet, u),
            below: lerp(a.below, b.below, u), middle: byMiddle ? lerp(a.middleHeight, b.middleHeight, u) : nil)
    }
}

/// The hush before a hit, and the hit: the lights go down `from` a time while the camera pushes in and the shake
/// grows, then at `hit` there is a white flash, a shake and a punch, and the lights come back. It adds to what the
/// shot already has, so set the shot's own camera first. Leave `from` and `hit` alone to follow the music.
func hushThenHit(
    _ t: Double, from: Double = Music.breakdown, hit: Double = Music.drop, night: Double = 0.5, dim: Double = 0.2,
    push: Double = 0.4, tremble: Double = 8, impact: Double = 26, into shot: inout Shot
) {
    if t >= from && t < hit {
        shot.night = max(shot.night, night * (dim > 0 ? clamp01((t - from) / dim) : 1))
        shot.camera.zoom += ramp(t, from, hit, 0, push, easeIn)
        shot.shake += ramp(t, from, hit, 0, tremble, easeIn)
    } else if t >= hit {
        shot.night = max(shot.night, night * (1 - clamp01((t - hit) / 0.15)))
        shot.flash = max(shot.flash, flash(t, hit, 0.7, decay: 8))
        shot.camera.zoom += punch(t, hit, 0.2)
        shot.shake += shake(t, hit, impact)
    }
}
