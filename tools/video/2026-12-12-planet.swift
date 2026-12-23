// The planet video, made 2026-12-12. Desktop Planet, a nature documentary played straight, 100 seconds long. Ginger
// sleeps on the Dock, ignores the cursor, and wakes to the brown mouse that lives in a hole at the end of the Dock. He
// migrates 40 points into some pixel grass, wiggles, pounces, chases it and misses by one pixel. He goes back to sleep
// as the desktop turns to Dark Mode, which is where it began.
//
// There is no voice: the narration is Georgia subtitles between black bars. The chase is drawn here, with the mouse
// video's sprites and drawing. The score is recorded strings over the theme's chiptune.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// A nature documentary about a desktop cat.
struct PlanetVideo: Video {
    let name = "planet"
    var length: Double { PlanetCue.end }
    #if PICTURE
    func scene(_ t: Double) -> Shot { planetScene(t) }
    var captions: [(Double, String)] { [] }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.planet() }
    func musicParts(_ parts: Set<Part>) -> Track { planetScore(parts) }
    var barLines: [Double] { Array(stride(from: 0, to: PlanetCue.end, by: 2)) }
    #endif
}

/// Every moment the picture and the sound share, in seconds, on the 120 bpm grid.
enum PlanetCue {
    // The cold open.
    static let dock = 5.5
    static let wide = 8.0
    static let face = 10.5
    static let species = 13.0
    static let title = 16.0
    // Act I: the wait.
    static let slept = 18.0
    static let baffled = 20.5
    static let stirs = 23.0
    static let rack = 25.0
    static let eye = 26.5
    static let eyeHalf = 26.9
    static let eyeShut = 27.9
    /// The mouse: eyes in its hole, its nose out, then out to sniff, with its species card.
    static let hole = 28.5
    static let nose = 28.9
    static let emerge = 29.3
    static let mouseCard = 29.5
    static let cello = 32.0
    static let freeze = 33.0
    static let narrow = 34.5
    static let patience = 36.5
    // Act II: the stalk.
    static let migration = 38.0
    static let invisible = 41.0
    static let mostly = 43.0
    static let grazes = 45.0
    static let pupils = 48.0
    static let widen = 48.6
    static let ears = 50.0
    static let flatten = [50.5, 51.0]
    static let wiggle = 52.0
    static let loadingBar = 54.0
    static let hush = 57.0
    // Act III: the chase.
    static let pounce = 58.0
    static let flees = 60.0
    static let chase = 62.0
    static let faster = 64.0
    /// The chase cuts between them on the beat, faster as it goes: mouse, cat, mouse, cat, mouse, both, mouse.
    static let chaseCuts = [61.0, 62.0, 63.0, 63.5, 64.0, 64.5, 65.0]
    static let skid = 65.5
    /// The skid as it happens, then twice more, slower each time.
    static let skidTakes = [65.5, 66.5, 67.5]
    /// The mouse doubles back, and he turns after it.
    static let doubles = 68.5
    static let turns = 69.5
    /// The hole, waiting, then the run to it.
    static let sight = 70.5
    static let closing = 71.5
    static let gap = 72.5
    static let countdown = [74.0, 75.0, 76.0]
    /// The cuts under the countdown, getting faster.
    static let countdownCuts = [74.0, 74.5, 75.0, 75.4, 75.7, 76.0]
    /// The last cut: its tail slips into the hole as his nose reaches the door, one pixel behind.
    static let dive = 76.0
    static let door = 76.35
    static let inside = 76.45
    static let silence = 77.0
    // Act IV: the aftermath.
    static let gone = 78.0
    static let strongest = 80.0
    static let survived = 82.5
    static let knows = 85.0
    static let always = 86.5
    static let yawn = 88.5
    static let curl = 91.0
    static let winter = 93.5
    static let endCard = 96.0
    static let end = 100.0

    /// The narration: when each line comes up, when it goes, and what it says.
    static let narration: [(from: Double, until: Double, text: String)] = [
        (0, 2.9, "Filmed over\nthree years."),
        (3.0, 5.4, "It has been on loop\nsince Tuesday."),
        (dock + 0.3, wide - 0.1, "Dawn breaks\nover the Dock."),
        (wide + 0.2, face - 0.05, "For the first time\never on camera..."),
        (face + 0.05, species - 0.1, "...one of its most\nelusive hunters."),
        (slept + 0.3, baffled - 0.1, "He has slept for\neleven hours."),
        (baffled + 0.2, stirs - 0.1, "Scientists remain\nbaffled."),
        (stirs + 0.3, rack - 0.1, "But today,\nsomething stirs."),
        (rack + 0.5, eye - 0.05, "A mouse."),
        (eyeHalf + 0.4, hole - 0.05, "Wrong mouse."),
        (cello + 0.1, freeze - 0.05, "He has seen it."),
        (freeze + 0.1, narrow - 0.05, "It has seen him\nsee it."),
        (narrow + 0.1, patience - 0.05, "Somewhere,\na cello plays."),
        (patience + 0.2, migration - 0.1, "Patience is\neverything."),
        (migration + 0.5, invisible - 0.1, "An epic migration."),
        (invisible + 0.3, mostly - 0.1, "Invisible."),
        (mostly + 0.5, grazes - 0.1, "Mostly."),
        (grazes + 0.3, pupils - 0.1, "It forages\nin the Trash."),
        (widen, ears - 0.05, "Closer."),
        (flatten[0], wiggle - 0.05, "Closer."),
        (wiggle + 0.3, loadingBar - 0.05, "The wiggle."),
        (loadingBar + 0.3, hush - 0.05, "Nature's\nloading bar."),
        (pounce, flees - 0.05, "POUNCE."),
        (flees + 0.2, chase - 0.05, "It flees."),
        (chase + 0.1, faster - 0.05, "He gives chase."),
        (faster, skid - 0.05, "Faster."),
        (skidTakes[1], doubles - 0.05, "Again, slower."),
        (doubles + 0.2, sight - 0.05, "It doubles back."),
        (sight + 0.1, closing - 0.05, "Its habitat\nis in sight."),
        (closing + 0.1, gap - 0.05, "The gap closes."),
        (gap + 0.1, countdown[0] - 0.05, "The crew could\nnot intervene."),
        (countdown[0], countdown[1] - 0.03, "3 pixels."),
        (countdown[1], countdown[2] - 0.03, "2 pixels."),
        (countdown[2], silence - 0.03, "1 pixel."),
        (gone + 0.5, strongest - 0.05, "Gone."),
        (strongest + 0.2, survived - 0.1, "Out here, only the\nstrongest survive."),
        (survived + 0.6, knows - 0.05, "He has survived."),
        (knows + 0.1, always - 0.05, "He knows this."),
        (always + 0.1, yawn - 0.05, "He has always\nknown this."),
        (yawn + 0.2, curl - 0.05, "And yet, he does\nnot mourn."),
        (curl + 0.3, winter - 0.05, "Maybe next time."),
        (winter + 0.3, endCard - 0.1, "Winter comes to\nthe desktop."),
    ]
}

#if PICTURE

/// Where things are on the desktop, in screen points.
enum PlanetPlace {
    /// The left edge of ginger's frame where he sleeps, and where the migration ends, 40 points on, in the grass.
    static let home = 40.0
    static let grass = 80.0
    /// The pixel grass along the Dock.
    static let grassFrom = 76.0
    static let grassTo = 200.0
    /// The left edge of the mouse's hole, at the right end of the Dock, and the middle of its way in.
    static let hole = 262.0
    static let holeMiddle = hole + 24
    /// Where the mouse sniffs and forages, in front of its hole and over the Trash.
    static let mouse = 206.0
    /// The Finder window the cursor parks on.
    static let window = CGRect(x: 196, y: 548, width: 220, height: 160)
    /// The middle of his sleeping face, which is on the left of the sleeping sprite.
    static let sleepingFace = CGPoint(x: home + 40, y: ground - 36)
}

// MARK: - The look

extension Grade {
    /// Golden hour: warm and soft.
    static let golden = Grade(
        gain: (1.13, 1.0, 0.84), lift: (0.035, 0.018, 0.0), saturation: 1.04, contrast: 1.05, exposure: 0.02)
    /// Night, for Dark Mode: blue and dark.
    static let night = Grade(
        gain: (0.72, 0.84, 1.12), lift: (0.0, 0.008, 0.04), saturation: 0.55, contrast: 1.06, exposure: -1.0)
    /// The migration map's frozen frame.
    static let map = Grade(
        gain: (1.0, 0.98, 0.92), lift: (0.04, 0.035, 0.02), saturation: 0.25, contrast: 0.9, exposure: -0.35)
}

/// The day's light through the film: night into golden dawn, day through the hunt, golden again after, then dusk and
/// night for Dark Mode.
func planetGrade(_ t: Double) -> Grade {
    let c = PlanetCue.self
    if t < c.dock { return Grade.mix(.night, .golden, steps(t / 4.5, 6)) }
    if t < c.slept { return .golden }
    if t < c.pounce { return Grade.mix(.golden, .day, (t - c.slept) / 6) }
    if t < c.gone { return .day }
    if t < c.winter { return Grade.mix(.golden, .dusk, (t - c.always) / (c.winter - c.always)) }
    return Grade.mix(.dusk, .night, steps((t - c.winter) / 2, 5))
}

/// `u` from 0 to 1 in `n` jumps, as a time-lapse moves.
func steps(_ u: Double, _ n: Double) -> Double { (clamp01(u) * n).rounded(.down) / n }

/// How dark the Dock is: 1 in Dark Mode. It flips on and off as the time-lapses pass.
func planetDarkMode(_ t: Double) -> Double {
    let c = PlanetCue.self
    if t < 2.0 { return 1 }
    if t < c.winter + 1.5 { return 0 }
    return 1
}

/// A camera in the middle of the picture: the desktop point `x`, `y` in the middle of the frame.
func planetCam(_ x: Double, _ y: Double, _ zoom: Double) -> Camera {
    Camera(x: x, zoom: zoom, below: 700, middle: y)
}

/// The wide shot that opens and closes the film, so the loop joins.
let planetWide = planetCam(200, 690, 1.25)

/// Black bars top and bottom, over the parts TikTok covers anyway.
let planetBars = 300.0

// MARK: - The desktop

/// A Finder window in screen points, light or, in Dark Mode, dark.
func drawFinderWindow(_ r: CGRect, dark: Double, ctx: CGContext) {
    func shade(_ light: Double, _ darkValue: Double) -> CGColor {
        CGColor(gray: lerp(light, darkValue, dark), alpha: 1)
    }
    ctx.saveGState()
    let body = CGPath(roundedRect: r, cornerWidth: 9, cornerHeight: 9, transform: nil)
    ctx.setShadow(offset: CGSize(width: 0, height: 6), blur: 18, color: CGColor(gray: 0, alpha: 0.4))
    ctx.addPath(body)
    ctx.setFillColor(shade(0.98, 0.17))
    ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(body)
    ctx.clip()
    // The sidebar, then the title bar's traffic lights.
    ctx.setFillColor(shade(0.9, 0.22))
    ctx.fill(CGRect(x: r.minX, y: r.minY, width: 56, height: r.height))
    for (i, (red, green, blue)) in [(1.0, 0.37, 0.34), (1.0, 0.74, 0.18), (0.16, 0.79, 0.25)].enumerated() {
        ctx.setFillColor(CGColor(srgbRed: red, green: green, blue: blue, alpha: 1))
        ctx.fillEllipse(in: CGRect(x: r.minX + 9 + Double(i) * 13, y: r.minY + 8, width: 8, height: 8))
    }
    // The sidebar's rows and a grid of folders.
    ctx.setFillColor(shade(0.75, 0.38))
    for row in 0..<5 {
        ctx.fill(CGRect(x: r.minX + 10, y: r.minY + 30 + Double(row) * 16, width: 34, height: 4))
    }
    for row in 0..<2 {
        for column in 0..<3 {
            let x = r.minX + 72 + Double(column) * 48
            let y = r.minY + 34 + Double(row) * 54
            guard x + 30 < r.maxX, y + 40 < r.maxY else { continue }
            ctx.setFillColor(CGColor(srgbRed: 0.33, green: 0.64, blue: 0.95, alpha: 1))
            ctx.addPath(
                CGPath(
                    roundedRect: CGRect(x: x, y: y, width: 32, height: 24), cornerWidth: 3, cornerHeight: 3,
                    transform: nil))
            ctx.fillPath()
            ctx.setFillColor(shade(0.7, 0.45))
            ctx.fill(CGRect(x: x + 2, y: y + 30, width: 28, height: 4))
        }
    }
    ctx.restoreGState()
}

/// The windows a time-lapse opens and shuts in fast-forward, from `from` to `until`.
func drawTimeLapseWindows(from: Double, until: Double, t: Double, dark: Double, ctx: CGContext) {
    guard t >= from && t < until else { return }
    for i in 0..<40 {
        let open = from + Double(i) * (until - from) / 40
        let shut = open + 0.25 + 0.6 * hash(i * 7 + 3)
        guard t >= open && t < min(shut, until) else { continue }
        let w = 120 + 130 * hash(i * 13 + 1)
        let h = 90 + 100 * hash(i * 17 + 2)
        let x = -20 + 360 * hash(i * 19 + 5)
        let y = 60 + (590 - h) * hash(i * 23 + 7)
        drawFinderWindow(CGRect(x: x, y: y, width: w, height: h), dark: dark, ctx: ctx)
    }
}

/// The cursor in a time-lapse: darting in from off the right of the screen, then between random spots.
func timeLapseCursor(_ t: Double, from: Double) -> CGPoint {
    let step = 0.14
    let i = Int(((t - from) / step).rounded(.down))
    let u = easeInOut((t - from) / step - Double(i))
    func spot(_ n: Int) -> CGPoint {
        n == 0 ? CGPoint(x: 600, y: 380) : CGPoint(x: 20 + 400 * hash(n * 31 + 9), y: 120 + 520 * hash(n * 37 + 4))
    }
    return lerp(spot(i), spot(i + 1), u)
}

/// The Dock in Dark Mode: its glass darkened, the icons left as they are.
func drawDarkDock(_ amount: Double, ctx: CGContext) {
    guard amount > 0 else { return }
    ctx.saveGState()
    ctx.addPath(dockPath)
    ctx.setFillColor(CGColor(srgbRed: 0.1, green: 0.1, blue: 0.13, alpha: 0.72 * amount))
    ctx.fillPath()
    // The icons, put back over the dark glass.
    let size = CGSize(width: Double(desktop.width) / pixelsPerPoint, height: Double(desktop.height) / pixelsPerPoint)
    for x in [13.0, 79, 144, 240] {
        ctx.saveGState()
        ctx.addPath(
            CGPath(
                roundedRect: CGRect(x: x, y: 769, width: 50, height: 53), cornerWidth: 11, cornerHeight: 11,
                transform: nil))
        ctx.clip()
        ctx.interpolationQuality = .high
        drawImage(desktop, in: CGRect(origin: .zero, size: size), ctx: ctx)
        ctx.restoreGState()
    }
    ctx.restoreGState()
}

/// Pixel grass along the Dock, from `from` to `to`. The back strip sits behind the cat and the front strip in front
/// of him. `sink` lowers the strip into the Dock, for shorter grass.
struct PlanetGrass: Layer {
    let front: Bool
    var from = PlanetPlace.grassFrom
    var to = PlanetPlace.grassTo
    var sink = 0.0
    var depth: Depth { front ? .front : .cats }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let name = "planet-grass-\(front ? "front" : "back")-\(Int(t / 0.6) % 2)"
        let image = sprite(name)
        let w = Double(image.width) * spritePixel
        let h = Double(image.height) * spritePixel
        ctx.saveGState()
        ctx.clip(to: CGRect(x: from, y: ground - h, width: to - from, height: h + 4))
        var x = from - (front ? 30 : 0)
        while x < to {
            drawSprite(name, x: x, y: ground - h + 4 + sink, ctx: ctx)
            x += w
        }
        ctx.restoreGState()
    }
}

/// Grass close to the lens, in video pixels: big, soft blades across the bottom of the picture.
func grassForeground(height top: Double, px: Double, sway: Double) -> (CGContext) -> Void {
    { ctx in
        let image = sprite("planet-grass-front-\(Int(sway / 0.6) % 2)")
        let w = Double(image.width) * px
        let h = Double(image.height) * px
        var x = -px * 7
        ctx.interpolationQuality = .none
        while x < width {
            drawImage(image, in: CGRect(x: x, y: top, width: w, height: h), ctx: ctx)
            x += w
        }
        ctx.setFillColor(CGColor(srgbRed: 30 / 255, green: 66 / 255, blue: 38 / 255, alpha: 1))
        ctx.fill(CGRect(x: 0, y: top + h - px, width: width, height: height))
    }
}

/// A big sprite filling the picture, in video pixels, such as an eye close-up.
func closeUp(_ name: String, scale: Double = 1) -> (CGContext) -> Void {
    { ctx in
        let image = sprite(name)
        let px = width / Double(image.width) * scale
        let w = Double(image.width) * px
        let h = Double(image.height) * px
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.interpolationQuality = .none
        drawImage(image, in: CGRect(x: width / 2 - w / 2, y: 960 - h / 2, width: w, height: h), ctx: ctx)
    }
}

// MARK: - Ginger

/// Asleep, breathing: the 2 sleeping frames, slow.
func planetSleeping(_ t: Double) -> Pose {
    Pose(animation: "sleep", frame: Int(t / 1.4) % 2)
}

/// A pose drawn from one of the video's own sprites, side on and facing right.
func planetPose(_ name: String, lift: Double = 0, flipped: Bool = false) -> Pose {
    Pose(animation: "stretch", flipped: flipped, lift: lift, sprite: name)
}

/// The gallop: gathered, then stretched out, every 0.07 seconds, bobbing.
func planetGallop(_ t: Double) -> Pose {
    let frame = Int(t / 0.07) % 2
    return planetPose("planet-gallop-\(frame)", lift: frame == 0 ? 2 : 0)
}

/// The wiggle, quickening as it goes, like a loading bar near the end.
func planetWiggle(_ t: Double) -> Pose {
    let since = max(0, t - PlanetCue.wiggle)
    let rate = 7 + 2.5 * since
    return planetPose("planet-wiggle-\(Int(since * rate) % 4)")
}

/// A Shot of ginger at `x` in `pose`, filmed by `camera` in the day's light.
func planetShot(
    _ t: Double, x: Double, _ pose: Pose, camera: Camera, cursor: CGPoint? = nil, mouse: MouseDrawing? = nil,
    grass: Bool = true, window: Bool = true, hole: Bool = true
) -> Shot {
    var shot = Shot()
    shot.catX = x
    shot.pose = pose
    shot.camera = camera
    shot.cursor = cursor
    let dark = planetDarkMode(t)
    if window {
        shot.draw(.desktop) { ctx in drawFinderWindow(PlanetPlace.window, dark: dark, ctx: ctx) }
    }
    shot.draw(.desktop) { ctx in
        drawDarkDock(dark, ctx: ctx)
        guard hole else { return }
        drawSprite("mouse-hole-3", x: PlanetPlace.hole, y: ground - 11 * spritePixel, ctx: ctx)
        if planetEyes(t) {
            drawSprite("mouse-eyes-0", x: PlanetPlace.hole + 18, y: ground - 5 * spritePixel, ctx: ctx)
        }
    }
    if grass {
        shot.add(PlanetGrass(front: false))
        shot.add(PlanetGrass(front: true))
    }
    if let mouse { shot.draw(.cats) { ctx in drawMouse(mouse, ctx: ctx) } }
    shot.look = Look(grade: planetGrade(t), bloom: 0.2, grain: 0.06)
    return shot
}

// MARK: - The mouse

/// Whether the mouse's eyes glint in its hole: on frame 0 and the end card, which make the loop, just before it comes
/// out, and once it has dived back in. They blink now and then.
func planetEyes(_ t: Double) -> Bool {
    let c = PlanetCue.self
    let showing =
        t < 1.4 || (t >= c.hole && t < c.nose) || t >= c.inside + 0.15
    return showing && (t + 1).truncatingRemainder(dividingBy: 2.3) >= 0.08
}

/// The mouse through the wait and the stalk: its nose out of its hole, then out to sniff about. It sits up and freezes
/// when it sees him, and goes back to foraging during the migration.
func planetMouse(_ t: Double) -> MouseDrawing? {
    let c = PlanetCue.self
    let spot = PlanetPlace.mouse
    let door = PlanetPlace.holeMiddle
    if t < c.nose { return nil }
    if t < c.emerge { return MouseDrawing(x: door - 22, sprite: "mouse-run-0", flipped: true, hiddenFrom: door) }
    if t < c.emerge + 0.5 {
        let u = easeOut((t - c.emerge) / 0.5)
        return MouseDrawing(
            x: lerp(door - 22, spot, u), sprite: "mouse-run-\(Int(t / 0.06) % 2)", flipped: true, hiddenFrom: door)
    }
    if t < c.freeze {
        let u = t - c.emerge - 0.5
        return MouseDrawing(x: spot - 4 * sin(u * 2.1), sprite: "mouse-run-\(Int(u / 0.35) % 2)", flipped: true)
    }
    if t < c.migration + 2 { return frozen(t, x: spot, flipped: true, tremble: t < c.freeze + 0.3) }
    // Foraging: shuffling back and forth over the Trash, a step at a time.
    let u = t - c.migration - 2
    return MouseDrawing(
        x: spot + 6 * sin(u * 1.4), sprite: "mouse-run-\(Int(u / 0.3) % 2)", flipped: cos(u * 1.4) < 0)
}

// MARK: - The cold open

func planetTimeLapse(_ t: Double, from: Double, until: Double) -> Shot {
    let dark = planetDarkMode(t)
    var shot = planetShot(
        t, x: PlanetPlace.home, planetSleeping(t), camera: planetWide, cursor: timeLapseCursor(t, from: from),
        grass: false, window: false)
    shot.layers.insert(
        Drawing(depth: .desktop) { ctx in
            drawTimeLapseWindows(from: from, until: until, t: t, dark: dark, ctx: ctx)
        }, at: 0)
    return shot
}

func planetColdOpen(_ t: Double) -> Shot {
    let c = PlanetCue.self
    let cuts = [
        Cut(at: 0) { t in
            // The time-lapse slows to a stop as the light settles.
            t < 4.6
                ? planetTimeLapse(t, from: 0, until: 4.6)
                : planetShot(
                    t, x: PlanetPlace.home, planetSleeping(t), camera: planetWide, grass: false, window: false)
        },
        Cut(at: c.dock) { t in
            let u = (t - c.dock) / (c.wide - c.dock)
            var shot = planetShot(
                t, x: PlanetPlace.home, planetSleeping(t),
                camera: planetCam(lerp(190, 150, u), 792, lerp(1.7, 2.1, u)), grass: false, window: false)
            shot.look?.foreground = planetSunHaze(0.5)
            return shot
        },
        Cut(at: c.wide) { t in
            var shot = planetShot(
                t, x: PlanetPlace.home, planetSleeping(t), camera: planetCam(210, 700, 1.3), grass: false,
                window: false)
            shot.look?.foreground = planetSunHaze(0.35)
            return shot
        },
        Cut(at: c.face) { t in
            let u = (t - c.face) / (c.species - c.face)
            let face = PlanetPlace.sleepingFace
            var shot = planetShot(
                t, x: PlanetPlace.home, planetSleeping(t), camera: planetCam(face.x + 6, face.y + 4, lerp(5.2, 5.6, u)),
                grass: false, window: false)
            shot.look?.backgroundBlur = 8
            return shot
        },
        Cut(at: c.species) { t in
            let face = PlanetPlace.sleepingFace
            let u = (t - c.species) / (c.title - c.species)
            var shot = planetShot(
                t, x: PlanetPlace.home, planetSleeping(t), camera: planetCam(face.x + 30, 767, lerp(3.0, 3.1, u)),
                grass: false, window: false)
            shot.look?.backgroundBlur = 6
            return shot
        },
    ]
    return edit(cuts, t)
}

/// Warm light from the top right, as a low sun would fall.
func planetSunHaze(_ amount: Double) -> (CGContext) -> Void {
    { ctx in
        let glow = CGGradient(
            colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
            colors: [
                CGColor(srgbRed: 1, green: 0.78, blue: 0.45, alpha: 0.45 * amount),
                CGColor(srgbRed: 1, green: 0.6, blue: 0.3, alpha: 0),
            ] as CFArray, locations: [0, 1])!
        ctx.drawRadialGradient(
            glow, startCenter: CGPoint(x: 1000, y: 330), startRadius: 0, endCenter: CGPoint(x: 1000, y: 330),
            endRadius: 1300, options: [])
    }
}

// MARK: - Act I: the wait

/// The cursor, the wrong mouse: drifting in from the right and parking on the Finder window, where it stays.
func planetCursor(_ t: Double) -> CGPoint {
    let c = PlanetCue.self
    return path([Key(c.stirs, 520, 600), Key(c.rack, 330, 640, easeOut)], t)
}

func planetActOne(_ t: Double) -> Shot {
    let c = PlanetCue.self
    let home = PlanetPlace.home
    let cuts = [
        Cut(at: c.slept) { t in
            planetShot(t, x: home, planetSleeping(t), camera: planetCam(200, 700, 1.3), grass: false)
        },
        Cut(at: c.baffled) { t in
            // The same pose from another angle: closer, from the other side.
            var pose = planetSleeping(t)
            pose.flipped = true
            var shot = planetShot(t, x: home, pose, camera: planetCam(110, 720, 2.6), grass: false)
            shot.look?.backgroundBlur = 6
            shot.look?.backgroundShift = CGPoint(x: 60, y: 0)
            return shot
        },
        Cut(at: c.stirs) { t in
            var shot = planetShot(
                t, x: home, planetSleeping(t), camera: planetCam(330, 630, 2.6), cursor: planetCursor(t),
                grass: false)
            shot.look?.cursorBlur = 14
            shot.look?.backgroundBlur = 2
            return shot
        },
        Cut(at: c.rack) { t in
            let u = easeInOut(clamp01((t - c.rack) / 1.0))
            var shot = planetShot(
                t, x: home, planetSleeping(t), camera: planetCam(330, 636, 2.6), cursor: planetCursor(t),
                grass: false)
            shot.look?.cursorBlur = lerp(14, 0, u)
            shot.look?.backgroundBlur = lerp(2, 20, u)
            return shot
        },
        Cut(at: c.eye) { t in
            // One eye opens halfway, takes in the cursor, and shuts again.
            planetCloseUp(t, t >= c.eyeHalf && t < c.eyeShut ? "planet-eye-half" : "planet-eye-shut")
        },
        Cut(at: c.hole) { t in
            // The end of the Dock: eyes in the hole, a nose, then the mouse. Framed high for its species card.
            var shot = planetShot(
                t, x: home, planetSleeping(t), camera: planetCam(PlanetPlace.hole - 6, ground + 12, 3.0),
                cursor: planetCursor(t), mouse: planetMouse(t), grass: false)
            shot.look?.backgroundBlur = 6
            return shot
        },
        Cut(at: c.cello) { t in planetCloseUp(t, "planet-eye-open", scale: 1.15) },
        Cut(at: c.freeze) { t in
            // The mouse, close, sat up and frozen.
            var shot = planetShot(
                t, x: home, planetSleeping(t), camera: planetCam(PlanetPlace.mouse + 44, ground - 24, 7),
                mouse: planetMouse(t), grass: false)
            shot.look?.backgroundBlur = 16
            return shot
        },
        Cut(at: c.narrow) { t in planetCloseUp(t, "planet-eyes-narrow") },
        Cut(at: c.patience) { t in
            planetShot(
                t, x: home, planetPose("planet-low"), camera: planetCam(190, 700, 1.3), cursor: planetCursor(t),
                mouse: planetMouse(t), grass: false)
        },
    ]
    return edit(cuts, t)
}

/// A close-up from one of the eye sprites, filling the picture.
func planetCloseUp(_ t: Double, _ name: String, scale: Double = 1) -> Shot {
    var shot = planetShot(t, x: PlanetPlace.home, planetSleeping(t), camera: planetWide, grass: false)
    shot.look?.foreground = closeUp(name, scale: scale)
    return shot
}

// MARK: - Act II: the stalk

/// Ginger's place in the stalk: the migration, 40 points into the grass.
func planetStalkX(_ t: Double) -> Double {
    let c = PlanetCue.self
    return ramp(t, c.migration + 0.3, c.invisible - 0.3, PlanetPlace.home, PlanetPlace.grass)
}

func planetActTwo(_ t: Double) -> Shot {
    let c = PlanetCue.self
    let x = PlanetPlace.grass
    let head = CGPoint(x: x + 23 * spritePixel, y: ground - 10 * spritePixel)
    let cuts = [
        Cut(at: c.migration) { t in planetMap(t) },
        Cut(at: c.invisible) { t in
            var shot = planetShot(
                t, x: x, planetPose("planet-low"), camera: planetCam(head.x, head.y + 6, 5.5), cursor: planetCursor(t),
                mouse: planetMouse(t))
            shot.layers.removeAll { ($0 as? PlanetGrass)?.front == true }
            shot.look?.foreground = grassForeground(height: 1000, px: 34, sway: t)
            shot.look?.foregroundBlur = 3
            shot.look?.backgroundBlur = 10
            return shot
        },
        Cut(at: c.mostly) { t in
            // The camera pulls back: he is very orange, and the grass is very short.
            let u = easeInOut(clamp01((t - c.mostly) / 1.6))
            return planetShot(
                t, x: x, planetPose("planet-low"),
                camera: planetCam(lerp(head.x, 210, u), lerp(head.y + 6, 690, u), lerp(5.5, 1.6, u)),
                cursor: planetCursor(t), mouse: planetMouse(t))
        },
        Cut(at: c.grazes) { t in
            // Low, through the grass, the mouse foraging in focus beyond it.
            var shot = planetShot(
                t, x: x, planetPose("planet-low"), camera: planetCam(PlanetPlace.mouse + 46, 712, 2.8),
                cursor: planetCursor(t), mouse: planetMouse(t))
            shot.look?.foreground = grassForeground(height: 1180, px: 30, sway: t)
            shot.look?.foregroundBlur = 14
            shot.look?.backgroundBlur = 9
            return shot
        },
        Cut(at: c.pupils) { t in planetCloseUp(t, t < c.widen ? "planet-eyes-narrow" : "planet-eyes-wide") },
        Cut(at: c.ears) { t in
            let name =
                t < c.flatten[0] ? "planet-low-wide" : t < c.flatten[1] ? "planet-low-flat-1" : "planet-low-flat-2"
            var shot = planetShot(
                t, x: x, planetPose(name), camera: planetCam(x + 21 * spritePixel, ground - 15 * spritePixel, 5),
                cursor: planetCursor(t), mouse: planetMouse(t))
            shot.look?.backgroundBlur = 12
            return shot
        },
        Cut(at: c.wiggle) { t in
            // The back end, over the grass, filling the frame.
            var shot = planetShot(
                t, x: x, planetWiggle(t), camera: planetCam(x + 9 * spritePixel, ground - 12 * spritePixel, 5.5),
                cursor: planetCursor(t), mouse: planetMouse(t))
            shot.look?.backgroundBlur = 12
            return shot
        },
        Cut(at: c.loadingBar) { t in
            let u = (t - c.loadingBar) / (c.hush - c.loadingBar)
            var shot = planetShot(
                t, x: x, planetWiggle(t),
                camera: planetCam(x + 15 * spritePixel, ground - 10 * spritePixel, lerp(4, 4.8, u)),
                cursor: planetCursor(t), mouse: planetMouse(t))
            shot.look?.backgroundBlur = 8
            return shot
        },
        Cut(at: c.hush) { _ in planetBlack() },
    ]
    return edit(cuts, t)
}

/// Nothing: a black frame.
func planetBlack() -> Shot {
    var shot = Shot()
    shot.catHidden = true
    shot.draw(.screen) { ctx in
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    }
    return shot
}

/// The migration map: the wide shot, frozen and faded like a map, with his route drawn on it.
func planetMap(_ t: Double) -> Shot {
    let c = PlanetCue.self
    let x = planetStalkX(t)
    var shot = planetShot(
        t, x: x,
        x > PlanetPlace.home + 1 && x < PlanetPlace.grass - 1
            ? planetPose("planet-stalk-\(Int(t / 0.25) % 4)")
            : x <= PlanetPlace.home + 1 ? planetSleeping(t) : planetPose("planet-low"),
        camera: planetCam(150, 700, 2.0), cursor: planetCursor(t), mouse: planetMouse(t))
    shot.look?.grade = .map
    shot.look?.grain = 0.09
    let start = CGPoint(x: PlanetPlace.home + 64, y: ground - 70)
    let finish = CGPoint(x: PlanetPlace.grass + 64, y: ground - 70)
    let camera = shot
    shot.draw(.screen) { ctx in
        let a = onScreen(start, shot: camera, t: t, screen: screen)
        let b = onScreen(finish, shot: camera, t: t, screen: screen)
        let drawn = easeInOut(clamp01((t - c.migration - 0.3) / 2.2))
        let ink = CGColor(srgbRed: 0.97, green: 0.93, blue: 0.82, alpha: 1)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 2), blur: 8, color: CGColor(gray: 0, alpha: 0.6))
        // The route, dotted, drawing out from where he slept.
        ctx.setStrokeColor(ink)
        ctx.setLineWidth(7)
        ctx.setLineCap(.round)
        ctx.setLineDash(phase: 0, lengths: [0.1, 20])
        ctx.move(to: a)
        ctx.addLine(to: lerp(a, b, drawn))
        ctx.strokePath()
        ctx.setLineDash(phase: 0, lengths: [])
        ctx.setFillColor(ink)
        ctx.fillEllipse(in: CGRect(x: a.x - 12, y: a.y - 12, width: 24, height: 24))
        if drawn >= 1 {
            ctx.setLineWidth(6)
            ctx.strokeEllipse(in: CGRect(x: b.x - 20, y: b.y - 20, width: 40, height: 40))
        }
        let label = georgiaLine("*40 px*", size: 60, colour: ink)
        ctx.setAlpha(clamp01((t - c.migration - 1.5) / 0.4))
        let labelWidth = CTLineGetTypographicBounds(label, nil, nil, nil)
        drawLine(label, at: CGPoint(x: (a.x + b.x) / 2 - labelWidth / 2, y: a.y - 46), ctx: ctx)
        // A compass, in the corner.
        let n = CGPoint(x: 900, y: 1430)
        ctx.setAlpha(clamp01((t - c.migration) / 0.4))
        ctx.setLineWidth(4)
        ctx.strokeEllipse(in: CGRect(x: n.x - 50, y: n.y - 50, width: 100, height: 100))
        ctx.move(to: CGPoint(x: n.x, y: n.y - 70))
        ctx.addLine(to: CGPoint(x: n.x - 16, y: n.y))
        ctx.addLine(to: CGPoint(x: n.x + 16, y: n.y))
        ctx.closePath()
        ctx.fillPath()
        drawLine(georgiaLine("N", size: 40, colour: ink), at: CGPoint(x: n.x - 14, y: n.y - 82), ctx: ctx)
        ctx.restoreGState()
    }
    return shot
}

// MARK: - Act III: the chase

/// The gallop, facing left, for the run back.
func planetGallopLeft(_ t: Double) -> Pose {
    var pose = planetGallop(t)
    pose.flipped = true
    return pose
}

func planetActThree(_ t: Double) -> Shot {
    let c = PlanetCue.self
    let cuts = [
        Cut(at: c.pounce) { t in planetPounce(t) },
        Cut(at: c.flees) { t in
            // He lands where the mouse was, between it and its hole. It is already leaving, out of the left.
            let u = t - c.flees
            let mouse = running(t, x: 140 - 250 * u, flipped: true, every: 0.04)
            let landing = clamp01(u / 0.25)
            let pose =
                landing < 1
                ? planetPose("planet-gallop-1", lift: 6 * (1 - landing)) : planetPose("planet-skid")
            var shot = planetShot(t, x: 170, pose, camera: planetCam(245, 690, 2.0), mouse: mouse)
            shot.look?.backgroundBlur = 4
            if u < 0.5 { shot.add(Dust(at: CGPoint(x: 240, y: ground), age: u, seed: 3)) }
            shot.shake = shake(t, c.flees + 0.25, 10)
            return shot
        },
        Cut(at: c.chaseCuts[0]) { t in planetChaseMouse(t, from: c.chaseCuts[0], x: 150, zoom: 4.5) },
        Cut(at: c.chaseCuts[1]) { t in planetChaseCat(t, from: c.chaseCuts[1], x: 150, zoom: 2.6) },
        Cut(at: c.chaseCuts[2]) { t in planetChaseMouse(t, from: c.chaseCuts[2], x: 130, zoom: 6) },
        Cut(at: c.chaseCuts[3]) { t in planetChaseCat(t, from: c.chaseCuts[3], x: 150, zoom: 5) },
        Cut(at: c.chaseCuts[4]) { t in
            planetChaseMouse(t, from: c.chaseCuts[4], x: 150, zoom: 3.4, lift: 24 * abs(sin((t - c.faster) * 9)))
        },
        Cut(at: c.chaseCuts[5]) { t in planetChaseBoth(t, from: c.chaseCuts[5]) },
        Cut(at: c.chaseCuts[6]) { t in planetChaseMouse(t, from: c.chaseCuts[6], x: 140, zoom: 5.5) },
        Cut(at: c.skid) { t in planetSkid(t) },
        Cut(at: c.doubles) { t in planetChaseMouse(t, from: c.doubles, x: 60, zoom: 4.5, right: true) },
        Cut(at: c.turns) { t in planetChaseCat(t, from: c.turns, x: 20, zoom: 2.6, right: true) },
        Cut(at: c.sight) { t in
            // The hole, empty and waiting, the camera pushing in.
            let u = (t - c.sight) / (c.closing - c.sight)
            var shot = planetShot(
                t, x: 0, planetGallop(t), camera: planetCam(290, ground - 30, lerp(3.2, 3.8, u)), grass: false)
            shot.catHidden = true
            return shot
        },
        Cut(at: c.closing) { t in planetRunHome(t, from: c.closing, gap: { _ in 24 }) },
        Cut(at: c.gap) { t in planetRunHome(t, from: c.gap, gap: { u in lerp(20, 6, clamp01(u / 1.5)) }) },
        Cut(at: c.countdownCuts[0]) { t in planetCountdownCat(t, gap: 3) },
        Cut(at: c.countdownCuts[1]) { t in planetCountdownMouse(t) },
        Cut(at: c.countdownCuts[2]) { t in planetCountdownCat(t, gap: 2) },
        Cut(at: c.countdownCuts[3]) { t in planetCountdownMouse(t) },
        Cut(at: c.countdownCuts[4]) { t in planetCountdownCat(t, gap: 2) },
        Cut(at: c.dive) { t in planetDive(t) },
        Cut(at: c.silence) { _ in planetBlack() },
    ]
    return edit(cuts, t)
}

/// The pounce, at a quarter speed: out of the grass, in the air, landing between the mouse and its hole. The mouse
/// looks up mid-nibble, sits up and bolts the other way, under him.
func planetPounce(_ t: Double) -> Shot {
    let c = PlanetCue.self
    let u = remap(t, [(c.pounce, 0), (c.flees, 0.5)])
    let x = lerp(PlanetPlace.grass, 150, u / 0.5)
    let lift = 18 * sin(.pi * clamp01(u / 0.6))
    let spot = PlanetPlace.mouse
    let mouse =
        u < 0.08
        ? planetMouse(c.pounce)
        : u < 0.2
            ? frozen(t, x: spot, flipped: true) : running(t, x: spot - 900 * (u - 0.2), flipped: true, every: 0.16)
    var shot = planetShot(
        t, x: x, Pose(animation: "leap", lift: lift), camera: planetCam(lerp(200, 230, u / 0.5), 650, 2.4),
        mouse: mouse)
    shot.look?.backgroundBlur = 5
    shot.add(Dust(at: CGPoint(x: PlanetPlace.grass + 60, y: ground), age: u, seed: 7))
    shot.add(Dust(at: CGPoint(x: PlanetPlace.grass + 90, y: ground), age: u * 0.8, seed: 8))
    return shot
}

/// Close on the mouse running flat out, left unless `right`, the camera tracking it. The hole stays out of the chase.
func planetChaseMouse(
    _ t: Double, from: Double, x: Double, zoom: Double, lift: Double = 0, right: Bool = false
) -> Shot {
    let mouse = running(t, x: x + (right ? 120 : -120) * (t - from), flipped: !right, lift: lift, every: 0.04)
    var shot = planetShot(
        t, x: 0, planetGallop(t), camera: planetCam(mouse.x + 40, ground - 20, zoom), mouse: mouse, grass: false,
        hole: false)
    shot.catHidden = true
    shot.look?.backgroundStreak = 40
    return shot
}

/// On him, galloping after it, left unless `right`, the camera tracking him. Close in, it holds on his face.
func planetChaseCat(_ t: Double, from: Double, x: Double, zoom: Double, right: Bool = false) -> Shot {
    let catX = x + (right ? 130 : -130) * (t - from)
    // His face is at the front of his frame, which is 128 points wide.
    let ahead = right ? 128 - 40.0 : 40
    let camera =
        zoom > 4
        ? planetCam(catX + ahead, ground - 14 * spritePixel, zoom) : planetCam(catX + (right ? 100 : 28), 690, zoom)
    var shot = planetShot(
        t, x: catX, right ? planetGallop(t) : planetGallopLeft(t), camera: camera, grass: false, hole: false)
    shot.look?.backgroundStreak = 40
    shot.add(SpeedLines())
    return shot
}

/// Both in one tracking shot, his nose a mouse length behind its tail.
func planetChaseBoth(_ t: Double, from: Double) -> Shot {
    let mouseX = 70 - 140 * (t - from)
    var shot = planetShot(
        t, x: mouseX + 115, planetGallopLeft(t), camera: planetCam(mouseX + 100, 700, 1.9),
        mouse: running(t, x: mouseX, flipped: true, every: 0.04), grass: false, hole: false)
    shot.look?.backgroundStreak = 40
    return shot
}

/// The overshoot and skid, then the same skid again at half speed and at a quarter speed, with a flash between.
func planetSkid(_ t: Double) -> Shot {
    let c = PlanetCue.self
    let takes = c.skidTakes
    let take = takes.lastIndex { $0 <= t } ?? 0
    let speed = [1.0, 0.5, 0.33][take]
    // Each take shows the same second of the run: the mouse has stopped dead, and he flies past it, to the left, and
    // skids. That is what lets it double back to its hole.
    let u = (t - takes[take]) * speed + (take == 0 ? 0 : 0.15)
    let skidFrom = 0.35
    let x = u < skidFrom ? 295 - 520 * u : 113 - 70 * easeOut(clamp01((u - skidFrom) / 0.4))
    var pose = u < skidFrom ? planetGallopLeft(t) : planetPose("planet-skid")
    pose.flipped = true
    var shot = planetShot(
        t, x: x, pose, camera: planetCam(165, 690, 1.8), mouse: frozen(t, x: 149, flipped: true), grass: false,
        hole: false)
    if u >= skidFrom {
        shot.add(Dust(at: CGPoint(x: x + 28, y: ground), age: (u - skidFrom) * 0.8, seed: 21))
        shot.add(Dust(at: CGPoint(x: x + 58, y: ground), age: (u - skidFrom) * 0.6, seed: 22))
    }
    let sinceTake = t - takes[take]
    shot.flash = take > 0 && sinceTake < 0.12 ? 0.6 * (1 - sinceTake / 0.12) : 0
    if take > 0 {
        shot.look?.grade.saturation *= 0.7
        shot.draw(.screen) { ctx in
            let label = georgiaLine(
                take == 1 ? "*1/2 speed*" : "*1/3 speed*", size: 44, colour: CGColor(gray: 1, alpha: 0.85))
            drawLine(label, at: CGPoint(x: 90, y: 480), ctx: ctx)
        }
    }
    return shot
}

/// How far his nose is from the left edge of his frame on the gallop, facing right.
let planetNoseFacingRight = 128.0

/// Running for home, both in one tracking shot, his nose `gap` points behind its tail.
func planetRunHome(_ t: Double, from: Double, gap: (Double) -> Double) -> Shot {
    let u = t - from
    let mouseX = 80 + 40 * u
    let nose = mouseX - gap(u)
    var shot = planetShot(
        t, x: nose - planetNoseFacingRight, planetGallop(t), camera: planetCam(mouseX, 700, 2.2),
        mouse: running(t, x: mouseX, flipped: false, every: 0.04), grass: false, hole: false)
    shot.look?.backgroundStreak = 40
    return shot
}

/// How high the mouse is in mid-hop through the countdown: its tail level with his nose.
let planetHop = 34.0

/// The countdown, close on him running right, the mouse's tail `gap` sprite pixels ahead of his nose.
func planetCountdownCat(_ t: Double, gap: Double) -> Shot {
    let nose = CGPoint(x: 100 + 40 * (t - PlanetCue.countdownCuts[0]), y: ground - 13 * spritePixel)
    let mouse = running(t, x: nose.x + gap * spritePixel, flipped: false, lift: planetHop, every: 0.04)
    var shot = planetShot(
        t, x: nose.x - planetNoseFacingRight, planetGallop(t), camera: planetCam(nose.x - 20, nose.y - 6, 6.5),
        mouse: mouse, grass: false, hole: false)
    shot.look?.backgroundStreak = 50
    shot.look?.backgroundBlur = 6
    return shot
}

/// The countdown, close on the mouse, running for it.
func planetCountdownMouse(_ t: Double) -> Shot {
    let x = 100 + 40 * (t - PlanetCue.countdownCuts[0]) + 2 * spritePixel
    var shot = planetShot(
        t, x: 0, planetGallop(t), camera: planetCam(x + 56, ground - 20 - planetHop, 6),
        mouse: running(t, x: x, flipped: false, lift: planetHop, every: 0.04), grass: false, hole: false)
    shot.catHidden = true
    shot.look?.backgroundStreak = 50
    return shot
}

/// The last pixel: its tail slips into the hole as his nose reaches the door, and he stops dead in it.
func planetDive(_ t: Double) -> Shot {
    let c = PlanetCue.self
    let door = PlanetPlace.hole
    // Its tail, one pixel ahead of his nose until he stops at the door.
    let tail = door + spritePixel + 190 * (t - c.door)
    let mouse =
        t < c.inside
        ? MouseDrawing(
            x: tail, sprite: "mouse-run-\(Int(t / 0.04) % 2)", hiddenFrom: PlanetPlace.holeMiddle) : nil
    // He stops with his front paw on the door: the skid's paw is 2 sprite pixels back from the edge of his frame.
    let stopped = t >= c.door
    let x = stopped ? door - 30 * spritePixel : tail - spritePixel - planetNoseFacingRight
    var shot = planetShot(
        t, x: x, stopped ? planetPose("planet-skid") : planetGallop(t), camera: planetCam(258, ground - 30, 3.6),
        mouse: mouse, grass: false)
    if stopped {
        shot.add(Dust(at: CGPoint(x: door - 20, y: ground), age: t - c.door, seed: 31))
        shot.shake = shake(t, c.door, 8)
    }
    return shot
}

// MARK: - Act IV: the aftermath

/// Sitting, staring at the hole, where the mouse's eyes stare back.
let planetSitting = Pose(animation: "sit", eyes: .gaze(1, 0))

/// The cursor's return: it drifts in and stops by his nose, and stays until he curls up. He does not look at it.
func planetCursorReturns(_ t: Double, face: CGPoint) -> CGPoint? {
    let c = PlanetCue.self
    guard t >= c.always && t < c.curl else { return nil }
    return path([Key(c.always, 520, face.y - 30), Key(c.always + 1.2, face.x + 46, face.y + 6, easeOut)], t)
}

func planetActFour(_ t: Double) -> Shot {
    let c = PlanetCue.self
    let home = PlanetPlace.home
    let face = CGPoint(x: home + faceOffset.x, y: ground + faceOffset.y)
    let cuts = [
        Cut(at: c.gone) { t in
            planetShot(t, x: home, planetSitting, camera: planetCam(200, 690, 1.3), grass: false)
        },
        Cut(at: c.strongest) { t in
            // A slow push in. He does not move.
            let u = (t - c.strongest) / (c.knows - c.strongest)
            return planetShot(
                t, x: home, planetSitting,
                camera: planetCam(lerp(200, face.x, u), lerp(690, face.y + 20, u), lerp(1.3, 3.4, easeInOut(u))),
                grass: false)
        },
        Cut(at: c.knows) { t in
            planetShot(t, x: home, planetSitting, camera: planetCam(face.x, face.y + 20, 3.4), grass: false)
        },
        Cut(at: c.always) { t in
            // Gazing off, at nothing.
            var shot = planetShot(
                t, x: home, Pose(animation: "sit", eyes: .gaze(-1, -1)),
                camera: planetCam(face.x + 30, face.y + 30, 2.6), cursor: planetCursorReturns(t, face: face),
                grass: false)
            shot.look?.backgroundBlur = 6
            return shot
        },
        Cut(at: c.yawn) { t in
            // The yawn, slowed down: eyes shut, mouth wide, for most of the shot.
            let u = t - c.yawn
            let yawning = u > 0.4 && u < 2.2
            let pose = Pose(
                animation: "sit", eyes: .named(yawning ? "closed" : "open-middle-middle"),
                mouth: yawning ? "yawn" : nil)
            var shot = planetShot(
                t, x: home, pose, camera: planetCam(face.x, face.y + 8, 4.2),
                cursor: planetCursorReturns(t, face: face),
                grass: false)
            shot.look?.backgroundBlur = 8
            return shot
        },
        Cut(at: c.curl) { t in
            // He settles: the sitting pose fades into the sleeping one, as the light goes.
            let u = clamp01((t - c.curl - 0.7) / 0.5)
            var shot = planetShot(t, x: home, planetSleeping(t), camera: planetCam(150, 710, 1.9), grass: false)
            shot.pose = Pose(animation: "sit", eyes: .named("closed"))
            let sleeping = planetSleeping(t)
            shot.catHidden = true
            shot.draw(.cats) { ctx in
                ctx.saveGState()
                ctx.setAlpha(1 - u)
                drawCat(coat: .ginger, catX: home, pose: Pose(animation: "sit", eyes: .named("closed")), t: t, ctx: ctx)
                ctx.setAlpha(u)
                drawCat(coat: .ginger, catX: home, pose: sleeping, t: t, ctx: ctx)
                ctx.restoreGState()
            }
            return shot
        },
        Cut(at: c.winter) { t in planetTimeLapse(t, from: c.winter, until: c.endCard - 0.3) },
        Cut(at: c.endCard) { t in
            // The mouse's eyes glint in its hole, as they do on frame 0.
            planetShot(t, x: home, planetSleeping(t), camera: planetWide, grass: false, window: false)
        },
    ]
    return edit(cuts, t)
}

// MARK: - The scene

func planetScene(_ t: Double) -> Shot {
    let c = PlanetCue.self
    var shot =
        t < c.title
        ? planetColdOpen(t)
        : t < c.slept
            ? planetBlack()
            : t < c.migration
                ? planetActOne(t)
                : t < c.pounce
                    ? planetActTwo(t)
                    : t < c.gone
                        ? planetActThree(t) : planetActFour(t)
    // Silence before the pounce and at the last pixel.
    shot.add(PlanetText())
    return shot
}

/// The bars, the narration, the species card, the title and the end card, over the graded picture.
struct PlanetText: Layer {
    var depth: Depth { .screen }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let c = PlanetCue.self
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: planetBars))
        ctx.fill(CGRect(x: 0, y: height - planetBars, width: width, height: planetBars))
        let shade = CGGradient(
            colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
            colors: [CGColor(gray: 0, alpha: 0.55), CGColor(gray: 0, alpha: 0)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(
            shade, start: CGPoint(x: 0, y: planetBars), end: CGPoint(x: 0, y: planetBars + 300), options: [])
        for line in c.narration { drawSubtitle(line.text, from: line.from, until: line.until, t: t, ctx: ctx) }
        drawSpeciesCard(
            "Felis dockus", ["Range: 1 screen", "Catches: 0", "Heartbeat: none"], age: t - c.species,
            until: c.title - c.species, ctx: ctx)
        drawSpeciesCard(
            "Mus deletus", ["Range: the Trash", "Diet: deleted files", "Predators: 1 (asleep)"],
            age: t - c.mouseCard, until: c.cello - c.mouseCard, step: 0.4, ctx: ctx)
        if t >= c.title && t < c.slept { drawTitle(age: t - c.title, ctx: ctx) }
        if t >= c.endCard { drawEndCard(age: t - c.endCard, ctx: ctx) }
    }
}

/// A species card: a rule drawing out, the Latin name, then the animal's stats, one a line, `step` seconds apart.
func drawSpeciesCard(
    _ name: String, _ stats: [String], age: Double, until: Double, step: Double = 0.5, ctx: CGContext
) {
    guard age >= 0 && age < until else { return }
    let out = clamp01((until - age) / 0.25)
    let left = 120.0
    let top = 1000.0
    let white = CGColor(gray: 1, alpha: 1)
    ctx.saveGState()
    // A dark band behind the card, fading out to the right, so it reads over the Dock.
    ctx.setAlpha(out * clamp01(age / 0.4))
    let band = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [CGColor(gray: 0, alpha: 0.7), CGColor(gray: 0, alpha: 0)] as CFArray, locations: [0.35, 1])!
    ctx.saveGState()
    ctx.clip(to: CGRect(x: 0, y: top - 110, width: width, height: 330))
    ctx.drawLinearGradient(band, start: CGPoint(x: 0, y: 0), end: CGPoint(x: width, y: 0), options: [])
    ctx.restoreGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 2), blur: 10, color: CGColor(gray: 0, alpha: 0.8))
    ctx.setAlpha(out)
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.9))
    ctx.fill(CGRect(x: left, y: top, width: 460 * easeOut(clamp01(age / 0.5)), height: 3))
    ctx.setAlpha(out * clamp01((age - 0.2) / 0.3))
    drawLine(
        georgiaLine(name, size: 72, colour: white, italic: true), at: CGPoint(x: left, y: top - 26), ctx: ctx)
    for (i, stat) in stats.enumerated() {
        ctx.setAlpha(out * clamp01((age - 0.6 - Double(i) * step) / 0.3))
        drawLine(
            georgiaLine(stat, size: 46, colour: CGColor(gray: 0.93, alpha: 1)),
            at: CGPoint(x: left, y: top + 66 + Double(i) * 54), ctx: ctx)
    }
    ctx.restoreGState()
}

/// The title, in the pixel font, on black.
func drawTitle(age: Double, ctx: CGContext) {
    let px = 13.0
    let alpha = min(clamp01(age / 0.3), clamp01((2 - age) / 0.4))
    ctx.saveGState()
    ctx.setAlpha(alpha)
    for (i, word) in ["DESKTOP", "PLANET"].enumerated() {
        let w = pixelTextWidth(word, px: px)
        drawPixelText(
            word, at: CGPoint(x: width / 2 - w / 2, y: 520 + Double(i) * 150), px: px, colour: pixelCream,
            ctx: ctx)
    }
    ctx.restoreGState()
}

/// The end card over the sleeping cat: the disclaimer, then its second line a beat later. It fades out before the
/// loop, as frame 0 has its own line.
func drawEndCard(age: Double, ctx: CGContext) {
    let fade = clamp01((PlanetCue.end - PlanetCue.endCard - 0.15 - age) / 0.35)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 3), blur: 14, color: CGColor(gray: 0, alpha: 0.85))
    let lines: [(String, Double, Double)] = [
        ("No mice were harmed", 0, 0), ("in the making of this film.", 0, 1),
        ("*Several hours of work were.*", 1.5, 2.6),
    ]
    for (text, delay, row) in lines {
        ctx.setAlpha(fade * clamp01((age - delay) / 0.4))
        let line = georgiaLine(text, size: 50, colour: CGColor(gray: 1, alpha: 1))
        let w = CTLineGetTypographicBounds(line, nil, nil, nil)
        drawLine(line, at: CGPoint(x: width / 2 - w / 2, y: 470 + row * 64), ctx: ctx)
    }
    ctx.restoreGState()
}

#endif

#if SOUND

// MARK: - Music

/// The real silences: no music at all, reverb included, before the pounce and at the last pixel.
let planetSilences: [(from: Double, until: Double)] = [
    (PlanetCue.hush, PlanetCue.pounce), (PlanetCue.silence, PlanetCue.gone),
]

/// 0 in a silence and 1 outside, with a 5 millisecond fade each side so the cut does not click.
func planetGate(_ t: Double) -> Double {
    planetSilences.reduce(1) { gate, silence in
        gate
            * (t < silence.from
                ? clamp01((silence.from - t) / 0.005) : t < silence.until ? 0 : clamp01((t - silence.until) / 0.005))
    }
}

/// The theme's chords by name, for the score's own progressions.
enum PlanetChord {
    static let f = 0
    static let c = 1
    static let dm = 2
    static let bb = 3
    static let gm = 4
    static let c7 = 5
}

/// The film's score: recorded strings, brass and timpani in a hall, with the theme's chiptune for the time-lapses and
/// the chase. The chord changes and the tune are all the theme's.
func planetScore(_ parts: Set<Part>) -> Track {
    let c = PlanetCue.self
    let hall = Track(seconds: c.end)
    let chip = Track(seconds: c.end)
    let k = PlanetChord.self

    // The time-lapses: the theme's arpeggio on a soft triangle, fast-forwarding, over sustained strings. The last one
    // runs Bb, Gm and C7 into the loop, which starts on F.
    planetArpeggio([k.f, k.c, k.dm], from: 0, until: 6, parts, into: chip)
    planetArpeggio([k.f, k.bb, k.gm, k.c7], from: 92, until: c.end, parts, into: chip)
    planetPad([(0, 2, k.f), (2, 4, k.c), (4, 6, k.dm)], gain: 0.35, parts, into: hall)
    planetPad([(92, 94, k.f), (94, 96, k.bb), (96, 98, k.gm), (98, 100, k.c7)], gain: 0.35, parts, into: hall)

    // Dawn: the tune at half speed on violins, the Dock in golden light, then a roll into the title.
    planetPad([(6, 10, k.f), (10, 14, k.c), (14, 16, k.dm)], gain: 0.45, parts, into: hall)
    planetTune(bars: [0, 1], at: 6, step: 0.5, instrument: Orchestra.violins, octave: 12, gain: 1.1, parts, into: hall)
    planetRoll(from: 14, until: c.title, parts, into: hall)
    planetHit(at: c.title, length: 1.4, release: 2.4, chord: k.f, parts, into: hall)

    // The wait: a held chord, and pizzicato ticking like a clock.
    planetPad(
        [(18, c.stirs, k.f), (c.stirs, c.hole, k.dm), (c.hole, c.cello, k.bb), (c.patience, 38, k.c)], gain: 0.5,
        parts, into: hall)
    planetTickTock(from: 18, until: c.hole, every: 1, parts, into: hall)
    planetTickTock(from: c.patience, until: 38, every: 0.5, gain: 0.6, parts, into: hall)
    if parts.contains(.chords) {
        Orchestra.violinTrem.play(74, at: c.rack, length: c.cello - c.rack, gain: 0.5, attack: 1.2, into: hall)
        // Wrong mouse: one pluck as the eye shuts.
        Orchestra.celloPizz.play(46, at: c.eyeShut, length: 0.4, gain: 1.4, into: hall)
    }
    // Somewhere, a cello plays: the theme's first bar, alone.
    planetTune(
        bars: [0], at: c.cello + 0.1, step: 0.36, instrument: Orchestra.cellosLoud, octave: -24, gain: 0.22,
        parts, into: hall)

    // The migration: 3 seconds of epic, for 40 points.
    planetEpic(at: c.migration, parts, into: hall)
    // Invisible: tiptoeing pizzicato in D minor.
    planetTune(
        bars: [2, 3], at: c.invisible, step: 0.25, instrument: Orchestra.violinPizz, octave: 12, gain: 1.2,
        parts, into: hall, staccato: true)
    planetTickTock(from: c.invisible, until: c.grazes, every: 0.5, gain: 0.8, roots: [50, 45], parts, into: hall)
    // The stalk: a low tremolo, a heartbeat, and the strings climbing a semitone at a time to the silence.
    // The samples are short, so the bow is taken again every 3 seconds, each fading into the next.
    for at in stride(from: c.grazes, to: c.hush, by: 3) where parts.contains(.bass) {
        Orchestra.celloTrem.play(
            53, at: at, length: min(3.4, c.hush - at), gain: 2.0, release: 0.6, attack: at == c.grazes ? 1 : 0.5,
            into: hall)
    }
    planetClimb(from: c.pupils, until: c.hush, parts, into: hall)
    planetHeartbeat(
        Array(stride(from: c.pupils, to: c.wiggle, by: 0.75)) + Array(stride(from: c.wiggle, to: c.hush, by: 0.5)),
        parts, into: hall)
    planetLoadingBar(from: c.wiggle, until: c.hush, parts, into: chip)

    // The chase: the theme's chiptune at full speed with the orchestra on every bar, from the pounce. It never gets
    // home: the countdown stops on Gm and C7, and the last pixel cuts off before the F.
    let chaseChords = [k.f, k.c, k.dm, k.bb, k.f, k.c, k.dm, k.bb]
    planetHit(at: c.pounce, length: 0.6, release: 0.4, chord: k.f, parts, into: hall)
    planetChase(chaseChords, from: c.pounce, parts, into: chip)
    for (i, chord) in chaseChords.enumerated() {
        planetStab(at: c.pounce + Double(i) * 2, chord: chord, parts, into: hall)
    }
    for (i, at) in c.countdown.enumerated() {
        planetStab(at: at, chord: i < 2 ? k.gm : k.c7, rising: i, parts, into: hall)
    }
    planetHeartbeat(c.countdown + c.countdown.map { $0 + 0.5 }, gain: 1.2, parts, into: hall)

    // The aftermath: one high note for "gone", a mock-heroic swell, then it deflates.
    if parts.contains(.melody) {
        Orchestra.violins.play(89, at: c.gone + 0.3, length: 1.5, gain: 0.5, release: 0.6, attack: 0.5, into: hall)
    }
    planetPad([(c.strongest, c.survived, k.f), (c.survived, c.knows, k.c)], gain: 0.5, brass: true, parts, into: hall)
    planetTune(
        bars: [0, 1], at: c.strongest, step: 0.3125, instrument: Orchestra.horn, octave: 0, gain: 1.4, parts,
        into: hall)
    if parts.contains(.drums) { Orchestra.timpaniLoud.play(0, at: c.strongest, length: 1.5, gain: 0.9, into: hall) }
    planetPad(
        [(c.knows, c.always, k.dm), (c.always, c.yawn, k.bb), (c.yawn, c.curl, k.f)], gain: 0.55, parts,
        into: hall)
    // The yawn: a lazy fall on the flute.
    if parts.contains(.melody) {
        Orchestra.flute.play(81, at: c.yawn + 0.4, length: 0.8, gain: 0.8, release: 0.3, attack: 0.15, into: hall)
        Orchestra.flute.play(77, at: c.yawn + 1.2, length: 1.0, gain: 0.7, release: 0.5, attack: 0.1, into: hall)
    }
    // Maybe next time: the turnaround, slowly, left hanging.
    planetPad([(c.curl, c.curl + 1.25, k.gm), (c.curl + 1.25, 92, k.c7)], gain: 0.45, parts, into: hall)
    planetTune(
        bars: [9], at: c.curl, step: 0.32, instrument: Orchestra.violins, octave: 12, gain: 0.9, parts,
        into: hall)

    let mixed = reverb(hall, wet: 0.45, length: c.end)
    let chipRoom = reverb(chip, wet: 0.15, length: c.end)
    // Recorded instruments come out quieter than the chiptune's waves, which the mix is set for.
    for i in mixed.samples.indices {
        let gate = Float(planetGate(Double(i) / sampleRate))
        mixed.samples[i] = (mixed.samples[i] * 2.2 + chipRoom.samples[i]) * gate
    }
    return mixed
}

/// Held strings on each (from, until, chord): violas and violins on the chord, cellos on the root. With `brass`, horns
/// and trombones join.
func planetPad(
    _ spans: [(Double, Double, Int)], gain: Double, brass: Bool = false, _ parts: Set<Part>, into track: Track
) {
    let o = Orchestra.self
    for (from, until, index) in spans {
        let length = until - from
        if parts.contains(.chords) {
            for note in Score.chords[index] {
                o.violins.play(
                    note, at: from, length: length, gain: 0.55 * gain, release: 0.6, attack: 0.5, from: 0.2,
                    into: track)
                if brass {
                    o.horn.play(
                        note - 12, at: from, length: length, gain: 0.5 * gain, release: 0.4, attack: 0.2,
                        into: track)
                }
            }
        }
        if parts.contains(.bass) {
            o.cellos.play(
                Score.roots[index], at: from, length: length, gain: gain, release: 0.6, attack: 0.4, from: 0.2,
                into: track)
            if brass {
                o.trombones.play(
                    Score.roots[index], at: from, length: length, gain: 0.6 * gain, release: 0.4,
                    attack: 0.2, into: track)
            }
        }
    }
}

/// Bars of the theme's tune from `at`, `step` seconds a half-beat, on one instrument, moved by `octave` semitones.
func planetTune(
    bars: [Int], at: Double, step: Double, instrument: Instrument, octave: Int, gain: Double, _ parts: Set<Part>,
    into track: Track, staccato: Bool = false
) {
    guard parts.contains(.melody) else { return }
    for (i, bar) in bars.enumerated() {
        for note in catmanTune(Score.melody[Score.form[bar]], at: at + Double(i * 8) * step, step: step) {
            instrument.play(
                note.note + octave, at: note.at, length: staccato ? 0.15 : note.length, gain: gain,
                release: staccato ? 0.1 : 0.25, attack: staccato ? 0.004 : 0.05, from: staccato ? 0 : 0.12,
                into: track)
        }
    }
}

/// Pizzicato on the beat, root and fifth in turn, like a clock.
func planetTickTock(
    from: Double, until: Double, every: Double, gain: Double = 1, roots: [Int] = [53, 48], _ parts: Set<Part>,
    into track: Track
) {
    guard parts.contains(.chords) else { return }
    for (i, at) in stride(from: from, to: until, by: every).enumerated() {
        Orchestra.celloPizz.play(roots[i % roots.count], at: at, length: 0.3, gain: 0.9 * gain, into: track)
    }
}

/// A timpani roll swelling into `until`, with a cymbal played backwards.
func planetRoll(from: Double, until: Double, _ parts: Set<Part>, into track: Track) {
    let length = until - from
    if parts.contains(.drums) {
        Orchestra.roll.play(0, at: from, length: length, gain: 2, swell: { u in 0.2 + 0.8 * u / length }, into: track)
    }
    if parts.contains(.transitions) {
        Orchestra.crash.playReversed(endingAt: until, length: length, gain: 0.3, into: track)
    }
}

/// The whole orchestra on one chord, with timpani, bass drum and a crash.
func planetHit(
    at: Double, length: Double, release: Double, chord: Int, _ parts: Set<Part>, into track: Track
) {
    let o = Orchestra.self
    let notes = Score.chords[chord]
    let root = Score.roots[chord]
    if parts.contains(.bass) {
        o.cellosLoud.play(root - 12, at: at, length: length, gain: 0.8, release: release, from: 0.05, into: track)
        o.trombones.play(root, at: at, length: length, gain: 0.6, release: release, into: track)
    }
    if parts.contains(.chords) {
        for note in notes {
            o.horn.play(note, at: at, length: length, gain: 0.7, release: release, into: track)
            o.violinsLoud.play(note + 12, at: at, length: length, gain: 0.7, release: release, from: 0.05, into: track)
        }
    }
    if parts.contains(.drums) {
        o.timpaniLoud.play(0, at: at, length: length + release, gain: 1.2, into: track)
        o.bassDrumLoud.play(0, at: at, length: length + release, gain: 0.9, into: track)
    }
    if parts.contains(.transitions) {
        o.crash.play(0, at: at, length: length + release, gain: 0.45, release: release, into: track)
    }
}

/// The migration: horns and violins take the theme's first bar grandly over a timpani roll, and stop dead on 41.
func planetEpic(at: Double, _ parts: Set<Part>, into track: Track) {
    let o = Orchestra.self
    let until = PlanetCue.invisible
    if parts.contains(.drums) {
        o.timpaniLoud.play(0, at: at, length: 1.2, gain: 1.1, into: track)
        o.roll.play(
            0, at: at + 1.5, length: until - at - 1.5, gain: 1.4, swell: { u in 0.4 + 0.6 * u / 1.5 },
            into: track)
    }
    planetPad([(at, until - 0.1, PlanetChord.f)], gain: 0.6, brass: true, parts, into: track)
    planetTune(
        bars: [0], at: at + 0.4, step: 0.3, instrument: o.violinsLoud, octave: 12, gain: 1.3, parts,
        into: track)
    planetTune(bars: [0], at: at + 0.4, step: 0.3, instrument: o.horn, octave: 0, gain: 1.0, parts, into: track)
    if parts.contains(.transitions) { o.crashSoft.play(0, at: at, length: 2, gain: 0.35, into: track) }
}

/// The strings climbing a semitone at a time from `from` to the silence, louder as they go.
func planetClimb(from: Double, until: Double, _ parts: Set<Part>, into track: Track) {
    guard parts.contains(.chords) else { return }
    let steps = 12
    let span = (until - from) / Double(steps)
    for i in 0..<steps {
        let u = Double(i) / Double(steps - 1)
        Orchestra.violinTrem.play(
            65 + i, at: from + Double(i) * span, length: span + 0.05, gain: 0.5 + 1.2 * u, release: 0.1,
            attack: 0.1, into: track)
    }
}

/// A heartbeat on each time: a double thump, with low mids a phone can play.
func planetHeartbeat(_ times: [Double], gain: Double = 0.8, _ parts: Set<Part>, into track: Track) {
    guard parts.contains(.drums) else { return }
    for at in times {
        for (offset, beat) in [(0.0, 1.0), (0.16, 0.6)] {
            Orchestra.bassDrum.play(0, at: at + offset, length: 0.35, gain: 0.8 * gain * beat, into: track)
            track.add(
                at: at + offset, length: 0.18, gain: 0.3 * gain * beat,
                glide(from: 190, to: 90, over: 0.12) >>> { $0 * exp(-$1 * 22) })
        }
    }
}

/// An orchestral stab on a bar's first beat: strings and brass, short, with timpani. `rising` lifts it for the
/// countdown.
func planetStab(at: Double, chord: Int, rising: Int = 0, _ parts: Set<Part>, into track: Track) {
    let o = Orchestra.self
    if parts.contains(.chords) {
        for note in Score.chords[chord] {
            o.violinsLoud.play(note + 12 + rising * 2, at: at, length: 0.25, gain: 0.7, release: 0.15, into: track)
            o.trombones.play(note - 12, at: at, length: 0.25, gain: 0.5, release: 0.15, into: track)
        }
    }
    if parts.contains(.drums) { o.timpani.play(0, at: at, length: 0.6, gain: 0.8, into: track) }
}

/// The theme's arpeggio on a triangle, a chord every 2 seconds from `from`, as the theme plays it in the hush.
func planetArpeggio(_ chords: [Int], from: Double, until: Double, _ parts: Set<Part>, into track: Track) {
    guard parts.contains(.chords) else { return }
    for (bar, index) in chords.enumerated() {
        let chord = Score.chords[index]
        let tones = chord + chord.map { $0 + 12 }
        for s in 0..<16 {
            let at = from + Double(bar) * 2 + Double(s) * 0.125
            guard at < until else { return }
            let f = midi(tones[Score.arpeggio[s % 8]] + 12)
            track.add(at: at, length: 0.12, gain: 0.1) { u in triangle(u * f) * min(1, u * 333) * exp(-u * 18) }
        }
    }
}

/// The wiggle's loading bar: a chiptune scale climbing faster and faster, cut by the silence.
func planetLoadingBar(from: Double, until: Double, _ parts: Set<Part>, into track: Track) {
    guard parts.contains(.transitions) else { return }
    let scale = [65, 67, 69, 70, 72, 74, 76, 77]
    var at = from
    var i = 0
    while at < until {
        let f = midi(scale[i % 8] + 12 * (i / 8))
        let gain = 0.03 + 0.04 * (at - from) / (until - from)
        track.add(at: at, length: 0.08, gain: gain) { u in square(u * f, duty: 0.25) * exp(-u * 25) }
        at += max(0.06, 0.4 * pow(0.9, Double(i)))
        i += 1
    }
}

/// The chase: the theme's chiptune at 120 bpm, a bar per chord from `from`: kick and clap, hi-hats, the bass in
/// octaves, the arpeggio and the tune.
func planetChase(_ chords: [Int], from: Double, _ parts: Set<Part>, into track: Track) {
    for (bar, index) in chords.enumerated() {
        let start = from + Double(bar) * 2
        let chord = Score.chords[index]
        for b in 0..<4 where parts.contains(.drums) {
            let t = start + Double(b) * Score.beat
            track.add(at: t, length: 0.2, gain: 0.8, glide(from: 160, to: 45, over: 0.08) >>> { $0 * exp(-$1 * 16) })
            if b % 2 == 1 {
                var noise = Noise(state: Seed.clap)
                var hp = 0.0
                track.add(at: t, length: 0.18, gain: 0.3) { u in
                    let n = noise.next()
                    defer { hp = n }
                    // A 2 millisecond fade-in, as a hard start on the beat pushes the encoded peak over full scale.
                    return (n - hp) * min(1, u * 500) * exp(-u * 22)
                }
            }
            var noise = Noise(state: Seed.hat)
            var hiss = 0.0
            track.add(at: t + Score.beat / 2, length: 0.05, gain: 0.1) { u in
                let n = noise.next()
                defer { hiss = n }
                return (n - hiss) * exp(-u * 90)
            }
        }
        for step in 0..<8 {
            let t = start + Double(step) * 0.25
            if parts.contains(.bass) {
                let f = midi(Score.roots[index] + (step % 2) * 12)
                track.add(at: t, length: 0.24, gain: 0.24) { u in triangle(u * f) * min(1, u * 333) * exp(-u * 6) }
            }
            if parts.contains(.melody), let note = Score.melody[index][step] {
                let f = midi(note + 12)
                track.add(at: t, length: 0.24, gain: 0.07) { u in
                    square(u * f * (1 + 0.004 * sin(u * 35))) * min(1, u * 200) * exp(-u * 5)
                }
            }
            for half in 0..<2 where parts.contains(.chords) {
                let tones = chord + chord.map { $0 + 12 }
                let f = midi(tones[Score.arpeggio[(step * 2 + half) % 8]] + 12)
                track.add(at: t + Double(half) * 0.125, length: 0.12, gain: 0.05) { u in
                    square(u * f, duty: 0.25) * min(1, u * 333) * exp(-u * 18)
                }
            }
        }
    }
    if parts.contains(.transitions) {
        var noise = Noise(state: Seed.crash)
        var hp = 0.0
        track.add(at: from, length: 1.4, gain: 0.16) { u in
            let n = noise.next()
            defer { hp = n }
            return (n - hp) * exp(-u * 3)
        }
    }
}

// MARK: - Sound effects

extension Effects {
    /// Grass brushing: a short hiss of filtered noise.
    func planetRustle(_ at: Double, gain: Double = 0.1) {
        var noise = Noise(state: seed &+ UInt64(at * 1000))
        var low = LowPass()
        var high = LowPass()
        track.add(at: at, length: 0.18, gain: gain) { u in
            let n = noise.next()
            return (low(n, cutoff: 5000) - high(n, cutoff: 1500)) * sin(.pi * u / 0.18)
        }
    }

    /// Paws on the Dock: soft 8-bit pats.
    func planetPaws(from: Double, until: Double, every: Double = 0.14) {
        for at in stride(from: from, to: until, by: every) {
            blip(at, 40 + Int(at * 10) % 3 * 3, gain: 0.05)
        }
    }

    /// The skid: a scrape that falls in pitch. `speed` below 1 slows it and drops it, as a slowed replay would.
    func planetSkid(_ at: Double, speed: Double) {
        let length = 0.45 / speed
        var noise = Noise(state: seed)
        var filter = LowPass()
        var phase = 0.0
        track.add(at: at, length: length, gain: 0.25) { u in
            let v = u * speed
            phase += lerp(1800, 700, v / 0.45) * speed / sampleRate
            let squeal = sin(2 * .pi * phase) * 0.5
            return (filter(noise.next(), cutoff: 2500 * speed) + squeal) * min(1, u * 60, (length - u) * 8)
        }
    }

    /// Breathing in his sleep: noise swelling in and out.
    func planetBreathing(from: Double, until: Double) {
        var at = from
        while at < until {
            var noise = Noise(state: seed)
            var low = LowPass()
            var high = LowPass()
            let length = min(2.0, until - at)
            track.add(at: at, length: length, gain: 0.05) { u in
                (low(noise.next(), cutoff: 1400) - high(noise.next(), cutoff: 350)) * sin(.pi * u / length)
            }
            at += 2.8
        }
    }

    /// The yawn, slowed down: a long squeak rising then falling.
    func planetYawn(_ at: Double) {
        var phase = 0.0
        let length = 1.8
        track.add(at: at, length: length, gain: 0.05) { u in
            phase += (420 + 300 * sin(.pi * u / length)) / sampleRate
            return sin(2 * .pi * phase) * sin(.pi * u / length)
        }
    }

    func planet() {
        let c = PlanetCue.self
        // A click as each window of the time-lapses opens.
        for (from, until) in [(0.0, 4.6), (c.winter, c.endCard - 0.3)] {
            for i in 0..<40 where Double(i).truncatingRemainder(dividingBy: 2) == 0 {
                click(from + Double(i) * (until - from) / 40)
            }
        }
        planetBreathing(from: c.face, until: c.title)
        // The mouse: its nose, out, and frozen at the sight of him.
        squeak(c.nose + 0.05)
        patter(c.emerge, c.emerge + 0.5)
        squeak(c.freeze, 1.25)
        squeak(c.freeze + 0.1, 1.35)
        // The wiggle in the grass.
        for at in stride(from: c.wiggle, to: c.hush, by: 0.25) { planetRustle(at, gain: 0.06) }
        // The pounce, slowed, then the landing as it flees.
        whoosh(c.pounce, length: 1.6, gain: 0.5)
        planetRustle(c.pounce, gain: 0.25)
        squeak(c.pounce + 0.35, 0.6)
        patter(c.flees, c.flees + 0.35)
        whoosh(c.flees + 0.1, length: 0.3, gain: 0.35)
        track.add(
            at: c.flees + 0.25, length: 0.3, gain: 0.8, glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
        // Its feet on its shots, his on his, both on the two-shot.
        let k = c.chaseCuts
        for (from, until) in [(k[0], k[1]), (k[2], k[3]), (k[4], k[5]), (k[5], k[6]), (k[6], c.skid)] {
            patter(from, until)
        }
        for (from, until) in [(k[1], k[2]), (k[3], k[4]), (k[5], k[6])] {
            planetPaws(from: from, until: until)
        }
        whoosh(c.faster, length: 0.4, gain: 0.3)
        // The skid, then its replays, each slower and lower.
        for (take, speed) in zip(c.skidTakes, [1.0, 0.5, 0.33]) {
            planetPaws(from: take, until: take + 0.3 / speed, every: 0.14 / speed)
            planetSkid(take + (take == c.skidTakes[0] ? 0.35 : 0.2 / speed), speed: speed)
        }
        // The run home: its feet all the way, his from when he turns, then his nose at the door as it gets in.
        squeak(c.doubles + 0.05, 1.3)
        patter(c.doubles, c.inside)
        planetPaws(from: c.turns, until: c.door)
        track.add(
            at: c.door, length: 0.3, gain: 0.6, glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
        squeak(c.inside - 0.05, 1.4)
        planetYawn(c.yawn + 0.4)
        planetBreathing(from: c.curl + 1.4, until: c.end)
    }
}

#endif
