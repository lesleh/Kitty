// Draws the picture of a TikTok video: 20 seconds, vertical, with the cats drawn from the app's own
// sprites, sitting on the Dock of a real desktop screenshot.
// Run it through tools/video/make-video.sh, which builds it with shared.swift and encodes the output with ffmpeg.
//
//   picture <repo> <screenshot> [cursor|coats|sphynx]   raw RGBA frames, 1080x1920 at 30 fps, to standard output

import AppKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO

// MARK: - Settings

let videoWidth = 1080
let videoHeight = 1920
let fps = 30.0

// The desktop is laid out in screen points. The screenshot is a Retina capture: 2 pixels to a point.
// The Dock positions below are measured from the screenshot this was made with.
let pixelsPerPoint = 2.0
/// Points per sprite pixel, as in the app.
let spritePixel = 4.0
/// The top edge of the Dock. The cat sits on it.
let ground = 755.0
/// Left edge of the cat's frame when it sits at home, above the Trash.
let home = 180.0
/// The middle of the cat's face when it sits at home.
let faceOffset = CGPoint(x: 64, y: -76)

let accent = CGColor(srgbRed: 0.96, green: 0.42, blue: 0.0, alpha: 1)
let ink = CGColor(srgbRed: 0.07, green: 0.07, blue: 0.08, alpha: 1)

// MARK: - Arguments and images

let arguments = CommandLine.arguments
guard (3...4).contains(arguments.count), let video = Video(rawValue: arguments.count == 4 ? arguments[3] : "cursor")
else {
    FileHandle.standardError.write("usage: picture <repo> <screenshot> [cursor|coats|sphynx]\n".data(using: .utf8)!)
    exit(2)
}
let repo = URL(fileURLWithPath: arguments[1])

func loadImage(_ url: URL) -> CGImage {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
        let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { fatalError("Cannot read the image at \(url.path)") }
    return image
}

var spriteCache: [String: CGImage] = [:]

/// A sprite from the app's asset catalog, by its asset name.
func sprite(_ name: String) -> CGImage {
    if let image = spriteCache[name] { return image }
    let folder = repo.appendingPathComponent("Kitty/Assets.xcassets/Cat/\(name).imageset")
    guard
        let file = try? FileManager.default.contentsOfDirectory(atPath: folder.path).first(where: {
            $0.hasSuffix(".png")
        })
    else { fatalError("The asset catalog has no image called \(name)") }
    let image = loadImage(folder.appendingPathComponent(file))
    spriteCache[name] = image
    return image
}

// MARK: - Maths

func lerp(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint { CGPoint(x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t)) }
func easeInOut(_ t: Double) -> Double { t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2 }
func easeOut(_ t: Double) -> Double { 1 - pow(1 - t, 3) }
func easeIn(_ t: Double) -> Double { t * t * t }
func easeOutBack(_ t: Double) -> Double { 1 + 2.70158 * pow(t - 1, 3) + 1.70158 * pow(t - 1, 2) }

/// A value that moves from `a` to `b` between two times.
func ramp(_ t: Double, _ t0: Double, _ t1: Double, _ a: Double, _ b: Double, _ ease: (Double) -> Double = easeInOut)
    -> Double
{
    lerp(a, b, ease(clamp01((t - t0) / (t1 - t0))))
}

struct Key {
    let t: Double
    let p: CGPoint
    var ease: (Double) -> Double = easeInOut
    init(_ t: Double, _ x: Double, _ y: Double, _ ease: @escaping (Double) -> Double = easeInOut) {
        self.t = t
        self.p = CGPoint(x: x, y: y)
        self.ease = ease
    }
}

/// A point that moves through keyframes. Each key's easing shapes the move into it.
func path(_ keys: [Key], _ t: Double) -> CGPoint {
    if t <= keys[0].t { return keys[0].p }
    for (a, b) in zip(keys, keys.dropFirst()) where t <= b.t {
        return lerp(a.p, b.p, b.ease((t - a.t) / (b.t - a.t)))
    }
    return keys[keys.count - 1].p
}

/// The frame a clip shows `t` seconds after it starts, or nil before it starts or after it ends.
func clipFrame(_ frames: [Int], _ times: [Double], _ t: Double) -> Int? {
    guard t >= 0 else { return nil }
    var end = 0.0
    for (frame, time) in zip(frames, times) {
        end += time
        if t < end { return frame }
    }
    return nil
}

func clipFrame(_ frames: [Int], every time: Double, _ t: Double) -> Int? {
    clipFrame(frames, Array(repeating: time, count: frames.count), t)
}

/// The app's pat hop: a quick rise, then a bouncy settle. In sprite pixels, whole ones like the app.
func hop(_ since: Double, height: Double = 4) -> Double {
    guard since >= 0 else { return 0 }
    if since < 0.12 { return (height * easeOut(since / 0.12)).rounded() }
    let u = since - 0.12
    guard u < 0.45 else { return 0 }
    return max(0, height * exp(-u * 8) * cos(u * 20)).rounded()
}

/// A short zoom-in on a beat, fading out.
func punch(_ t: Double, _ at: Double, _ amount: Double = 0.1) -> Double {
    t >= at ? amount * exp(-(t - at) * 9) : 0
}

/// Camera shake in video pixels, fading over 0.3 seconds.
func shake(_ t: Double, _ at: Double, _ amount: Double = 16) -> Double {
    t >= at && t < at + 0.3 ? amount * (1 - (t - at) / 0.3) : 0
}

/// A repeatable pseudo-random number from 0 to 1.
func hash(_ n: Int) -> Double {
    var x = UInt64(truncatingIfNeeded: n &* 2_654_435_761 &+ 1_013_904_223)
    x ^= x >> 13
    x = x &* 0x5bd1_e995
    x ^= x >> 15
    return Double(x % 10_000) / 10_000
}

// MARK: - The cat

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
}

/// The columns of each animation's bottom row that get a ground shadow, from CatArt.swift.
let shadows: [String: Range<Int>] = [
    "sit": 6..<30, "swat-left": 6..<30, "swat-right": 6..<30, "groom": 6..<30, "knead": 6..<30,
    "crouch": 6..<30, "sleep": 5..<30, "walk": 3..<27, "stretch": 3..<29, "leap": 3..<29,
]

/// Effects by name, placed on the app's window grid: 10 rows above the 32-pixel frame.
let effectPlaces: [String: [(String, Int, Int)]] = [
    "heart": [("cat-effect-heart-0", 13, 2)],
    "purr": [("cat-effect-purr-0", 22, 5)],
    "sleep": [("cat-effect-sleep-0", 15, 15), ("cat-effect-sleep-1", 20, 7)],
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

// MARK: - Shots

struct Camera {
    var x: Double
    var zoom: Double
    /// Where the cat's feet sit on screen, in video pixels. Low by default, under the captions and effects.
    var feet = 1540.0
    /// Points of extra water allowed below the screenshot, so the cat can sit higher in the frame.
    var below = 0.0
}

/// The opening and ending put the cat higher, so the Dock shows above TikTok's caption and username.
let opening = Camera(x: home + faceOffset.x, zoom: 2.3, feet: 1350, below: 30)

struct Burst {
    let at: CGPoint
    let age: Double
    let seed: Int
}

/// Another cat in the shot, for shots of the whole row.
struct RowCat {
    var coat: Coat
    var x: Double
    var pose: Pose
}

/// Everything drawn in one frame.
struct Shot {
    var coat = Coat.ginger
    var catX = home
    var pose = Pose()
    var effectScale = 1.0
    /// The main cat is a dark shape with glowing eyes and a question mark: the next coat, still a secret.
    var mystery = false
    /// Whether a mystery cat has its question mark.
    var questionMark = true
    /// More cats, drawn behind the main one.
    var others: [RowCat] = []
    var cursor: CGPoint? = nil
    var cursorPress = 0.0
    var ripples: [(CGPoint, Double)] = []
    var camera = Camera(x: home + faceOffset.x, zoom: 2.4)
    var shake = 0.0
    var flash = 0.0
    var night = 0.0
    var speedLines = false
    var dust: [Burst] = []
}

let swatClip = ([0, 1, 2, 3, 4], [0.14, 0.07, 0.07, 0.16, 0.12])
/// The paw hits at the start of the swipe frame, this long into the swat.
let swatHitsAfter = 0.21
let swish = [1, 0, 2, 0]

func clicks(_ times: [Double], at point: CGPoint, _ t: Double, into shot: inout Shot) {
    for click in times where t >= click {
        let age = t - click
        if age < 0.1 { shot.cursorPress = 1 - age / 0.1 }
        if age < 0.4 { shot.ripples.append((point, age)) }
    }
}

/// 0 to 3 s. The paw hits the cursor on the first frame. A flash-forward then shows glimpses of the best
/// moments to come, and the story picks up with a second swat on the beat.
/// The camera pushes in throughout, so it never looks like a still.
func hook(_ t: Double) -> Shot {
    if t >= Cue.glimpses[0] && t < Cue.story { return glimpse(t) }
    var shot = Shot()
    shot.cursor = path(
        [
            Key(0, 306, 668), Key(0.2, 352, 596, easeOut), Key(Cue.story, 334, 606), Key(1.75, 300, 672, easeOut),
            Key(2.02, 300, 672), Key(2.25, 440, 560, easeOut),
        ], t)
    shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: home)
    if let frame = clipFrame(swatClip.0, swatClip.1, t - Cue.swats[0] + swatHitsAfter)
        ?? clipFrame(swatClip.0, swatClip.1, t - Cue.swats[1] + swatHitsAfter)
    {
        shot.pose = Pose(animation: "swat-right", frame: frame)
    }
    shot.camera = opening
    shot.camera.zoom =
        ramp(t, 0, 3, 2.3, 2.6, { $0 }) + punch(t, Cue.swats[0], 0.12) + punch(t, Cue.swats[1], 0.14)
    shot.shake = shake(t, Cue.swats[0], 22) + shake(t, Cue.swats[1], 22)
    return shot
}

/// The flash-forward: a quarter-second glimpse of a later shot at each cue, with a flash on the cut.
/// The pounce plays at a little over half speed, so the leap reads.
func glimpse(_ t: Double) -> Shot {
    let glimpses: [(shot: (Double) -> Shot, from: Double, rate: Double)] = [
        (pounce, 7.95, 0.6), (zoomies, 9.8, 1), (pat, Cue.pats[0], 1), ({ coats($0) }, Cue.coats + 0.25, 1),
    ]
    let index = Cue.glimpses.lastIndex(where: { $0 <= t })!
    let since = t - Cue.glimpses[index]
    let glimpse = glimpses[index]
    var shot = glimpse.shot(glimpse.from + since * glimpse.rate)
    shot.flash = max(shot.flash, 0.3 * exp(-since * 20))
    return shot
}

let headPat = CGPoint(x: 238, y: 646)

/// 3 to 4.5 s. One pat: a hop, a silent meow and a heart.
func pat(_ t: Double) -> Shot {
    var shot = Shot()
    shot.cursor = path([Key(3.0, 318, 640), Key(3.25, headPat.x, headPat.y, easeOut)], t)
    clicks([Cue.pats[0]], at: headPat, t, into: &shot)
    if t < Cue.pats[0] {
        shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: home)
    } else {
        let since = t - Cue.pats[0]
        shot.pose = Pose(eyes: .named("happy"), mouth: since < 0.6 ? "open" : nil, effects: ["heart"], lift: hop(since))
        shot.effectScale = easeOutBack(clamp01(since / 0.2))
    }
    shot.camera.zoom = ramp(t, 3.0, 4.5, 2.4, 2.65) + punch(t, 3.5, 0.06)
    return shot
}

/// 4.5 to 6 s. Three quick pats and the cat purrs, shivering a pixel side to side.
func purr(_ t: Double) -> Shot {
    var shot = Shot()
    let pats = Array(Cue.pats.dropFirst())
    shot.cursor = headPat
    clicks(pats, at: headPat, t, into: &shot)
    let last = pats.last(where: { $0 <= t }) ?? pats[0]
    let since = t - last
    if t < 5.0 {
        shot.pose = Pose(eyes: .named("happy"), mouth: since < 0.2 ? "open" : nil, effects: ["heart"], lift: hop(since))
    } else {
        shot.pose = Pose(eyes: .named("happy"), effects: ["purr"], offsetX: Int(t * 20) % 2, lift: hop(since))
        shot.effectScale = easeOutBack(clamp01(since / 0.2))
    }
    shot.camera.zoom = 2.65 + (t >= 5.0 ? 0.3 * easeOut(clamp01((t - 5.0) / 0.25)) : 0) + punch(t, 4.75, 0.05)
    return shot
}

let landedX = 60.0

/// 6 to 9 s. A parked cursor: the cat crouches, wiggles and pounces, in slow motion.
func pounce(_ t: Double) -> Shot {
    var shot = Shot()
    shot.cursor = path(
        [Key(6.0, 10, 590), Key(6.4, 94, 690, easeOut), Key(Cue.landing, 94, 690), Key(8.75, 30, 600, easeOut)], t)
    let lean = ramp(t, Cue.leap, Cue.landing, 0, 1)
    shot.camera = Camera(x: lerp(169, 128, lean), zoom: lerp(1.7, 2.1, lean) + punch(t, Cue.landing, 0.16))
    if t < 6.6 {
        shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: home)
    } else if t < Cue.wiggle {
        shot.pose.eyes = .named("hunting")
    } else if t < Cue.leap {
        shot.pose = Pose(animation: "crouch", frame: clipFrame([0, 1, 0, 1, 0, 1], every: 0.12, t - Cue.wiggle) ?? 1)
    } else if t < Cue.landing {
        // Fast take-off and landing, slow in the middle.
        let u = (t - Cue.leap) / (Cue.landing - Cue.leap)
        let progress = 0.4 * u + 0.6 * (0.5 + 4 * pow(u - 0.5, 3))
        shot.catX = lerp(home, landedX, progress)
        shot.pose = Pose(animation: "leap", flipped: true, lift: sin(.pi * progress) * 6)
    } else {
        shot.catX = landedX
        shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: landedX)
    }
    shot.shake = shake(t, Cue.landing, 26)
    shot.flash = t >= Cue.landing ? 0.35 * exp(-(t - Cue.landing) * 12) : 0
    if t >= Cue.leap { shot.dust.append(Burst(at: CGPoint(x: home + 64, y: ground), age: t - Cue.leap, seed: 1)) }
    if t >= Cue.landing {
        shot.dust.append(Burst(at: CGPoint(x: landedX + 64, y: ground), age: t - Cue.landing, seed: 2))
    }
    return shot
}

/// 9 to 11 s. Zoomies along the Dock, with the camera chasing.
func zoomies(_ t: Double) -> Shot {
    var shot = Shot()
    let u = t - Cue.zoomies
    shot.catX = -30 + 205 * u
    shot.pose = Pose(animation: "walk", frame: Int(u / 0.07) % 4)
    shot.camera = Camera(x: shot.catX + 64 + 25, zoom: 1.8)
    shot.speedLines = true
    for step in 0..<8 where u >= Double(step) * 0.28 {
        let start = Double(step) * 0.28
        shot.dust.append(Burst(at: CGPoint(x: -30 + 205 * start + 40, y: ground), age: u - start, seed: 10 + step))
    }
    return shot
}

/// 11 to 13 s. A wash, from the app's grooming clip, a little faster.
func groom(_ t: Double) -> Shot {
    var shot = Shot()
    let frame = clipFrame([0, 1, 0, 1, 0, 1, 2, 3, 2, 3, 2], every: 0.18, t - Cue.groom) ?? 2
    shot.pose = Pose(animation: "groom", frame: frame)
    shot.camera.zoom = ramp(t, Cue.groom, Cue.nap, 2.7, 2.9)
    return shot
}

/// 13 to 16 s. Asleep in the dark, then the cursor moves: wake, yawn and stretch on the drop.
func nap(_ t: Double) -> Shot {
    var shot = Shot()
    if t < 14.05 {
        let breath = Int(max(0, t - Cue.nap) / 0.5) % 2
        shot.pose = Pose(animation: "sleep", frame: breath, effects: ["sleep"], effectsRise: breath)
    } else if t < 14.95 {
        shot.pose = Pose(eyes: .named("closed"), mouth: "yawn")
    } else {
        shot.pose = Pose(animation: "stretch")
    }
    if t >= Cue.wake {
        shot.cursor = path(
            [Key(Cue.wake, 430, 560), Key(14.25, 320, 610, easeOut), Key(15.2, 300, 600), Key(Cue.coats, 312, 606)], t)
    }
    shot.night = t < Cue.wake ? 0.42 : 0.42 * (1 - clamp01((t - Cue.wake) / 0.15))
    shot.flash = t >= Cue.wake ? 0.4 * exp(-(t - Cue.wake) * 10) : 0
    shot.camera.zoom = (t < Cue.wake ? ramp(t, Cue.nap, Cue.wake, 2.3, 2.55) : 2.3) + punch(t, Cue.wake, 0.15)
    shot.shake = shake(t, Cue.wake, 12)
    return shot
}

let roulette: [Coat] = [.calico, .black, .brownTabby, .ginger]

/// 16 to 18 s. Every coat in turn, a new one on each eighth note.
func coats(_ t: Double, roulette: [Coat] = roulette) -> Shot {
    var shot = Shot()
    let step = Int((t - Cue.coats) / 0.25)
    let since = t - Cue.coats - Double(step) * 0.25
    shot.coat = roulette[step % roulette.count]
    shot.pose = Pose(
        eyes: since < 0.12 ? .named("happy") : .gaze(0, 0), mouth: step % 2 == 1 && since < 0.15 ? "open" : nil,
        lift: hop(since, height: 3))
    shot.flash = 0.3 * exp(-since * 25)
    shot.camera.zoom = 2.5 + punch(t, Cue.coats + Double(step) * 0.25, 0.04)
    return shot
}

/// 18 to 20 s. The name, a blep, then the cursor darts back in and the swat winds up, so the loop
/// restarts on the hit, with the same framing as the first frame.
func outro(_ t: Double) -> Shot {
    var shot = Shot()
    shot.camera = opening
    let dart = 19.35
    shot.cursor = path([Key(Cue.outro, 600, 615), Key(dart, 600, 615), Key(19.75, 306, 668, easeOut)], t)
    if t >= dart {
        shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: home)
    } else {
        shot.pose.eyes = t >= 18.85 && t < 19.0 ? .named("closed") : .gaze(0, 0)
    }
    if t >= 18.35 && t < 19.4 { shot.pose.mouth = "tongue" }
    if let frame = clipFrame(swish, every: 0.18, t - 18.6) { shot.pose.frame = frame }
    if let frame = clipFrame(swatClip.0, swatClip.1, t - duration + swatHitsAfter) {
        shot.pose = Pose(animation: "swat-right", frame: frame)
    }
    return shot
}

func scene(_ t: Double) -> Shot {
    switch video {
    case .cursor: cursorScene(t)
    case .coats: coatsScene(t)
    case .sphynx: sphynxScene(t)
    }
}

func cursorScene(_ t: Double) -> Shot {
    switch t {
    case ..<3: hook(t)
    case ..<4.5: pat(t)
    case ..<6: purr(t)
    case ..<Cue.zoomies: pounce(t)
    case ..<Cue.groom: zoomies(t)
    case ..<Cue.nap: groom(t)
    case ..<Cue.coats: nap(t)
    case ..<Cue.outro: coats(t)
    default: outro(t)
    }
}

/// On-screen text, each shown until the next one. *Stars* mark words in the accent colour,
/// and a line starting with ~ is set small.
let cursorCaptions: [(Double, String)] = [
    (0.0, "I made a cat that\nhates my *cursor*"),
    (3.0, "but it *loves*\nhead pats"),
    (4.5, "3 pats =\n*purr mode*"),
    (6.0, "so I left my\ncursor still..."),
    (Cue.leap, "*big mistake*"),
    (Cue.zoomies, "*orange cat*\nbehavior"),
    (Cue.groom, "mandatory\n*self-care* break"),
    (Cue.nap, "when I ignore it:\n*nap time*"),
    (Cue.wake, "I wiggle the mouse:\n*big stretch*"),
    (Cue.coats, "I've drawn\n*4 cats* so far"),
    (Cue.outro, "I called it *Critters*\n~what should it do next?"),
]

// MARK: - The coat showcase

/// The four coats in a row along the Dock, each window's left edge, spaced so the row fills the frame.
let row: [(coat: Coat, x: Double)] = [(.ginger, 30), (.calico, 130), (.black, 230), (.brownTabby, 330)]
/// A wide shot of the row, with the cats high enough that the Dock shows above TikTok's caption.
let rowCamera = Camera(x: home + faceOffset.x, zoom: 1.15, feet: 1450, below: 100)
/// Where the cursor rests beside each cat in the row, waiting to be swatted.
let rests = row.map { CGPoint(x: $0.x + faceOffset.x + 50, y: 668) }

/// The whole row, each cat posed by `pose`, given its place in the row and its window's left edge.
func rowShot(_ pose: (Int, Double) -> Pose) -> Shot {
    var shot = Shot()
    let cats = row.enumerated().map { i, cat in RowCat(coat: cat.coat, x: cat.x, pose: pose(i, cat.x)) }
    shot.coat = cats[0].coat
    shot.catX = cats[0].x
    shot.pose = cats[0].pose
    shot.others = Array(cats.dropFirst())
    shot.camera = rowCamera
    return shot
}

/// 0 to 2 s. The row bats the cursor along like a pinball, left to right, one swat a beat. The first swat
/// lands on the first frame.
func domino(_ t: Double) -> Shot {
    var keys = [Key(0, rests[0].x, rests[0].y)]
    for (i, hit) in CoatCue.swats.enumerated().dropLast() {
        keys += [
            Key(hit + 0.02, rests[i].x, rests[i].y), Key(hit + 0.18, rests[i].x + 50, 596, easeOut),
            Key(hit + 0.32, rests[i + 1].x, rests[i + 1].y, easeIn),
        ]
    }
    let last = CoatCue.swats[3]
    keys += [Key(last + 0.02, rests[3].x, rests[3].y), Key(last + 0.25, 560, 560, easeOut)]
    let cursor = path(keys, t)
    var shot = rowShot { i, x in
        if let frame = clipFrame(swatClip.0, swatClip.1, t - CoatCue.swats[i] + swatHitsAfter) {
            return Pose(animation: "swat-right", frame: frame)
        }
        return Pose(eyes: eyes(lookingAt: cursor, catX: x))
    }
    shot.cursor = cursor
    for hit in CoatCue.swats {
        shot.camera.zoom += punch(t, hit, 0.04)
        shot.shake += shake(t, hit, 10)
    }
    return shot
}

/// 4 to 7 s. The calico looks at the camera, then washes, from the app's grooming clip.
func calicoGroom(_ t: Double) -> Shot {
    var shot = Shot()
    shot.coat = .calico
    let frames = [0, 1, 0, 1, 0, 1, 2, 3, 2, 3, 2]
    if let frame = clipFrame(frames, every: 0.22, t - CoatCue.calico - 0.5) {
        shot.pose = Pose(animation: "groom", frame: frame)
    } else {
        shot.pose.eyes = .gaze(0, 0)
    }
    shot.camera.zoom = ramp(t, CoatCue.calico, CoatCue.black, 2.6, 2.9) + punch(t, CoatCue.calico, 0.08)
    return shot
}

/// 13 to 14 s. Lights out: the whole row asleep, while the music builds.
func lightsOut(_ t: Double) -> Shot {
    var shot = rowShot { i, _ in
        let breath = Int(max(0, t - CoatCue.lightsOut + Double(i) * 0.13) / 0.5) % 2
        return Pose(animation: "sleep", frame: breath, effects: ["sleep"], effectsRise: breath)
    }
    shot.night = 0.42
    shot.camera.zoom = ramp(t, CoatCue.lightsOut, CoatCue.reveal, 1.15, 1.2)
    return shot
}

/// 14 to 18 s. On the drop, the mystery cat hops in, then swats the cursor like the rest.
func mystery(_ t: Double) -> Shot {
    var shot = Shot()
    shot.mystery = true
    let since = t - CoatCue.reveal
    let enter = CoatCue.mysterySwat - 0.7
    if t >= enter {
        shot.cursor = path(
            [Key(enter, 470, 600), Key(16.75, 306, 668, easeOut), Key(17.02, 306, 668), Key(17.25, 440, 560, easeOut)],
            t)
    }
    let blinking = t >= 15.3 && t < 15.45
    shot.pose = Pose(
        eyes: blinking ? .named("closed") : eyes(lookingAt: shot.cursor, catX: home), lift: hop(since, height: 6))
    if let frame = clipFrame(swatClip.0, swatClip.1, t - CoatCue.mysterySwat + swatHitsAfter) {
        shot.pose = Pose(animation: "swat-right", frame: frame)
    }
    shot.night = 0.42 * (1 - clamp01(since / 0.15))
    shot.flash = 0.45 * exp(-since * 10)
    shot.camera.zoom =
        ramp(t, CoatCue.reveal, CoatCue.outro, 2.4, 2.6) + punch(t, CoatCue.reveal, 0.15)
        + punch(t, CoatCue.mysterySwat, 0.1)
    shot.shake = shake(t, CoatCue.reveal, 14) + shake(t, CoatCue.mysterySwat, 16)
    return shot
}

/// 18 to 20 s. The row again, blinking and swishing their tails. The cursor comes in from the left and the
/// first cat winds up its swat, so the loop restarts on the hit.
func coatsOutro(_ t: Double) -> Shot {
    let enter = 19.3
    let cursor = t >= enter ? path([Key(enter, -20, 640), Key(19.75, rests[0].x, rests[0].y, easeOut)], t) : nil
    var shot = rowShot { i, x in
        if i == 0, let frame = clipFrame(swatClip.0, swatClip.1, t - duration + swatHitsAfter) {
            return Pose(animation: "swat-right", frame: frame)
        }
        let blink = CoatCue.outro + 0.6 + Double(i) * 0.3
        var pose = Pose(eyes: t >= blink && t < blink + 0.15 ? .named("closed") : eyes(lookingAt: cursor, catX: x))
        if let frame = clipFrame(swish, every: 0.18, t - CoatCue.outro - 0.3 - Double(i) * 0.35) { pose.frame = frame }
        return pose
    }
    shot.cursor = cursor
    return shot
}

func coatsScene(_ t: Double) -> Shot {
    var shot: Shot
    switch t {
    case ..<CoatCue.ginger: shot = domino(t)
    case ..<CoatCue.calico: shot = zoomies(t - CoatCue.ginger + Cue.zoomies)
    case ..<CoatCue.black: shot = calicoGroom(t)
    case ..<CoatCue.tabby:
        shot = pounce(t - CoatCue.black + 6.0)
        shot.coat = .black
    case ..<CoatCue.lightsOut:
        let moved = t - CoatCue.tabby + 3.0
        shot = moved < 4.5 ? pat(moved) : purr(moved)
        shot.coat = .brownTabby
    case ..<CoatCue.reveal: shot = lightsOut(t)
    case ..<CoatCue.outro: shot = mystery(t)
    default: shot = coatsOutro(t)
    }
    return shot
}

let coatsCaptions: [(Double, String)] = [
    (0.0, "I made *4 cats*\nfor my Mac"),
    (CoatCue.ginger, "the ginger:\n*one brain cell*"),
    (CoatCue.calico, "the calico:\n*high maintenance*"),
    (CoatCue.black, "the black cat:\n*certified void*"),
    (CoatCue.tabby, "the tabby:\n*needs constant pats*"),
    (CoatCue.lightsOut, "but there's room\nfor *one more*..."),
    (CoatCue.reveal, "which colour\nshould be *next*?"),
    (CoatCue.guesses, "grey? tuxedo?\n*siamese?*"),
    (CoatCue.outro, "tell me your\n*cat's colour*\n~I'll draw it next"),
]

// MARK: - The Sphynx reply

/// 0 to 3 s. The mystery cat swats the cursor on the first frame, then a flash on the next beat turns it into
/// the Sphynx, which swats again on the beat. The same framing and cursor as the cursor video's opening.
func sphynxHook(_ t: Double) -> Shot {
    var shot = Shot()
    shot.coat = .sphynx
    shot.cursor = path(
        [
            Key(0, 306, 668), Key(0.2, 352, 596, easeOut), Key(Cue.story, 334, 606), Key(1.75, 300, 672, easeOut),
            Key(2.02, 300, 672), Key(2.25, 440, 560, easeOut),
        ], t)
    let since = t - SphynxCue.reveal
    if since < 0 {
        // No question mark: it would sit under the caption on the first frame, which is the cover.
        shot.mystery = true
        shot.questionMark = false
        shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: home)
    } else {
        shot.pose = Pose(
            eyes: since < 0.5 ? .named("happy") : eyes(lookingAt: shot.cursor, catX: home),
            mouth: since < 0.4 ? "open" : nil, lift: hop(since, height: 6))
        shot.flash = 0.5 * exp(-since * 10)
    }
    if let frame = clipFrame(swatClip.0, swatClip.1, t - Cue.swats[0] + swatHitsAfter)
        ?? clipFrame(swatClip.0, swatClip.1, t - Cue.swats[1] + swatHitsAfter)
    {
        shot.pose = Pose(animation: "swat-right", frame: frame)
    }
    shot.camera = opening
    shot.camera.zoom =
        ramp(t, 0, 3, 2.3, 2.6, { $0 }) + punch(t, Cue.swats[0], 0.12) + punch(t, SphynxCue.reveal, 0.15)
        + punch(t, Cue.swats[1], 0.14)
    shot.shake = shake(t, Cue.swats[0], 22) + shake(t, SphynxCue.reveal, 14) + shake(t, Cue.swats[1], 22)
    return shot
}

/// The coat roulette for the Sphynx video: the other four once each, then the Sphynx hopping on every step.
let sphynxRoulette: [Coat] = [.ginger, .calico, .black, .brownTabby, .sphynx, .sphynx, .sphynx, .sphynx]

func sphynxScene(_ t: Double) -> Shot {
    switch t {
    case ..<3: return sphynxHook(t)
    case Cue.coats..<Cue.outro: return coats(t, roulette: sphynxRoulette)
    default:
        var shot = cursorScene(t)
        shot.coat = .sphynx
        return shot
    }
}

let sphynxCaptions: [(Double, String)] = [
    (0.0, "you asked for\na *sphynx cat*"),
    (SphynxCue.reveal, "so I *drew one*"),
    (3.0, "no fur,\n*all ears*"),
    (4.5, "*very* into\nhead pats"),
    (6.0, "same old\n*cursor beef*"),
    (Cue.leap, "*big mistake*"),
    (Cue.zoomies, "no fur =\n*aerodynamic*"),
    (Cue.groom, "grooming...\n*what exactly?*"),
    (Cue.nap, "needs a\n*tiny blanket*"),
    (Cue.wake, "*big stretch*\n~wrinkles everywhere"),
    (Cue.coats, "that's *5 cats*\nnow"),
    (Cue.outro, "keep them *coming*\n~which cat next?"),
]

// MARK: - Drawing

let width = Double(videoWidth)
let height = Double(videoHeight)

/// Draws an image with its top-left corner at the rect's origin, in a context whose y axis points down.
func drawImage(_ image: CGImage, in rect: CGRect, flipped: Bool = false, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: flipped ? rect.maxX : rect.minX, y: rect.maxY)
    ctx.scaleBy(x: flipped ? -1 : 1, y: -1)
    ctx.draw(image, in: CGRect(origin: .zero, size: rect.size))
    ctx.restoreGState()
}

func drawSprite(_ name: String, x: Double, y: Double, flipped: Bool = false, scale: Double = 1, ctx: CGContext) {
    let image = sprite(name)
    let w = Double(image.width) * spritePixel
    let h = Double(image.height) * spritePixel
    // Scale about the sprite's middle, for the pop-in of effects.
    let rect = CGRect(x: x + w * (1 - scale) / 2, y: y + h * (1 - scale) / 2, width: w * scale, height: h * scale)
    drawImage(image, in: rect, flipped: flipped, ctx: ctx)
}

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
    let body = "cat-\(coat.rawValue)-\(pose.animation)-\(pose.frame)"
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

    if let eyes = pose.eyes {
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

/// The macOS arrow pointer, tip at `point`, in screen points.
func drawCursor(at point: CGPoint, press: Double, ctx: CGContext) {
    let outline: [(Double, Double)] = [(0, 0), (0, 17), (4, 13.2), (6.6, 19.3), (9.2, 18.2), (6.6, 12.2), (12, 12.2)]
    let arrow = CGMutablePath()
    arrow.addLines(between: outline.map { CGPoint(x: $0.0, y: $0.1) })
    arrow.closeSubpath()
    ctx.saveGState()
    ctx.translateBy(x: point.x, y: point.y)
    let squeeze = 1 - 0.15 * press
    ctx.scaleBy(x: squeeze, y: squeeze)
    ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: CGColor(gray: 0, alpha: 0.45))
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    ctx.setLineJoin(.round)
    ctx.setLineWidth(2.4)
    ctx.setStrokeColor(CGColor(gray: 1, alpha: 1))
    ctx.addPath(arrow)
    ctx.strokePath()
    ctx.setFillColor(CGColor(gray: 0, alpha: 1))
    ctx.addPath(arrow)
    ctx.fillPath()
    ctx.endTransparencyLayer()
    ctx.restoreGState()
}

func drawRipple(at point: CGPoint, age: Double, ctx: CGContext) {
    let u = age / 0.4
    let r = lerp(4, 24, easeOut(u))
    let circle = CGRect(x: point.x - r, y: point.y - r, width: r * 2, height: r * 2)
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.28 * (1 - u)))
    ctx.fillEllipse(in: circle)
    ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.95 * (1 - u)))
    ctx.setLineWidth(2.5)
    ctx.strokeEllipse(in: circle)
}

/// Chunky pixel streaks trailing a running cat.
func drawSpeedLines(catX: Double, t: Double, ctx: CGContext) {
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.75))
    for i in 0..<7 {
        let length = 28 + 12 * floor(hash(i) * 5)
        let travel = (t * 520 + Double(i) * 41).truncatingRemainder(dividingBy: 150)
        let x = catX + 8 - travel - length
        let y = ground - 24 - Double(i) * 13
        let snap = { (v: Double) in (v / spritePixel).rounded() * spritePixel }
        ctx.fill(CGRect(x: snap(x), y: snap(y), width: snap(length), height: spritePixel))
    }
}

/// A puff of pixel dust that flies up and out, then falls and fades.
func drawDust(_ burst: Burst, ctx: CGContext) {
    guard burst.age < 0.5 else { return }
    let fade = 1 - burst.age / 0.5
    for i in 0..<9 {
        let angle = Double.pi * (1.1 + 0.8 * hash(burst.seed * 31 + i))
        let speed = 60 + 90 * hash(burst.seed * 17 + i)
        let x = burst.at.x + cos(angle) * speed * burst.age
        let y = burst.at.y - 2 + sin(angle) * speed * burst.age * 0.6 + 160 * burst.age * burst.age
        ctx.setFillColor(CGColor(srgbRed: 1, green: 0.97, blue: 0.9, alpha: 0.85 * fade))
        ctx.fill(CGRect(x: x - 2, y: min(y, ground - 4), width: spritePixel, height: spritePixel))
    }
}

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

let captions =
    switch video {
    case .cursor: cursorCaptions
    case .coats: coatsCaptions
    case .sphynx: sphynxCaptions
    }
let laidCaptions = captions.map { ($0.0, layOut($0.1)) }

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

let vignette = CGGradient(
    colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
    colors: [CGColor(gray: 0, alpha: 0), CGColor(gray: 0, alpha: 0.32)] as CFArray, locations: [0.5, 1])!

/// Water from beside the Dock, stretched under the bottom of the screenshot and darkened towards the edge.
/// It only shows behind TikTok's own buttons, when the cat sits high in the frame.
func drawWaterBelow(_ desktop: CGImage, screen: CGSize, depth: Double, ctx: CGContext) {
    guard let water = desktop.cropping(to: CGRect(x: 640, y: 1540, width: 500, height: 144)) else { return }
    drawImage(water, in: CGRect(x: 0, y: screen.height - 2, width: screen.width, height: depth + 4), ctx: ctx)
    let shade = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [CGColor(gray: 0, alpha: 0), CGColor(gray: 0, alpha: 0.7)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(
        shade, start: CGPoint(x: 0, y: screen.height), end: CGPoint(x: 0, y: screen.height + depth), options: [])
}

func render(_ t: Double, desktop: CGImage, screen: CGSize, ctx: CGContext) {
    let shot = scene(t)
    ctx.saveGState()
    ctx.translateBy(x: 0, y: height)
    ctx.scaleBy(x: 1, y: -1)
    ctx.setFillColor(CGColor(gray: 0, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

    // The camera: points to video pixels, kept inside the 9:16 crop of the desktop.
    let scale = width / screen.width * shot.camera.zoom
    let halfW = width / 2 / scale
    let halfH = height / 2 / scale
    let wobble = shot.shake / scale
    let cx = min(max(shot.camera.x + wobble * sin(t * 83), halfW), screen.width - halfW)
    let cameraY = ground - (shot.camera.feet - height / 2) / scale
    let cy = min(max(cameraY + wobble * cos(t * 71), halfH), screen.height + shot.camera.below - halfH)

    ctx.saveGState()
    ctx.translateBy(x: width / 2, y: height / 2)
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: -cx, y: -cy)
    ctx.interpolationQuality = .high
    let desktopSize = CGSize(
        width: Double(desktop.width) / pixelsPerPoint, height: Double(desktop.height) / pixelsPerPoint)
    if shot.camera.below > 0 { drawWaterBelow(desktop, screen: screen, depth: shot.camera.below, ctx: ctx) }
    drawImage(desktop, in: CGRect(origin: .zero, size: desktopSize), ctx: ctx)
    if shot.speedLines { drawSpeedLines(catX: shot.catX, t: t, ctx: ctx) }
    for burst in shot.dust { drawDust(burst, ctx: ctx) }
    for cat in shot.others { drawCat(coat: cat.coat, catX: cat.x, pose: cat.pose, t: t, ctx: ctx) }
    drawCat(
        coat: shot.coat, catX: shot.catX, pose: shot.pose, effectScale: shot.effectScale, mystery: shot.mystery,
        questionMark: shot.questionMark, t: t, ctx: ctx)
    for (point, age) in shot.ripples { drawRipple(at: point, age: age, ctx: ctx) }
    if let cursor = shot.cursor { drawCursor(at: cursor, press: shot.cursorPress, ctx: ctx) }
    ctx.restoreGState()

    let full = CGRect(x: 0, y: 0, width: width, height: height)
    if shot.night > 0 {
        ctx.setFillColor(CGColor(srgbRed: 0.03, green: 0.05, blue: 0.2, alpha: shot.night))
        ctx.fill(full)
    }
    let centre = CGPoint(x: width / 2, y: height / 2)
    ctx.drawRadialGradient(
        vignette, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: 1150,
        options: [.drawsAfterEndLocation])
    if shot.flash > 0 {
        ctx.setFillColor(CGColor(gray: 1, alpha: shot.flash))
        ctx.fill(full)
    }
    if let caption = laidCaptions.last(where: { $0.0 <= t }) {
        // The first caption is there from frame 0, which TikTok uses as the cover by default.
        drawCaption(caption.1, age: caption.0 == 0 ? 1 : t - caption.0, ctx: ctx)
    }
    ctx.restoreGState()
}

// MARK: - Main

let desktop = loadImage(URL(fileURLWithPath: arguments[2]))
let screenHeight = Double(desktop.height) / pixelsPerPoint
// A 9:16 crop from the left edge, which keeps the whole of the Dock in the screenshot.
let screen = CGSize(width: screenHeight * width / height, height: screenHeight)
guard Double(desktop.width) / pixelsPerPoint >= screen.width else {
    fatalError("The screenshot is too narrow for 9:16")
}

let ctx = CGContext(
    data: nil, width: videoWidth, height: videoHeight, bitsPerComponent: 8, bytesPerRow: videoWidth * 4,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

let only = ProcessInfo.processInfo.environment["FRAME"].flatMap(Int.init)
for n in only.map({ [$0] }) ?? Array(0..<Int(duration * fps)) {
    render(Double(n) / fps, desktop: desktop, screen: screen, ctx: ctx)
    fwrite(ctx.data!, 1, videoWidth * videoHeight * 4, stdout)
}
fflush(stdout)
