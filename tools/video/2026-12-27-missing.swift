// Missing: Benjie puts up a missing poster for a catgirl who is not missing and whom he has never met. The cursor, his
// human, only helps. Then he gets bored and falls asleep, and the posters keep going up. Nothing says whose crush it is.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Benjie looks for a catgirl, and has some help.
struct MissingVideo: Video {
    let name = "missing"
    #if PICTURE
    func scene(_ t: Double) -> Shot { missingScene(t) }
    var captions: [(Double, String)] { missingLines }
    var pixelCaptions: PixelCaptions? {
        PixelCaptions(
            missingLines, hits: MissingCue.smacks.map { (at: $0, big: false) }, pulseFrom: .infinity)
    }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.missing() }
    func musicParts(_ parts: Set<Part>) -> Track { missingMusic(parts) }
    #endif
}

/// Every moment the picture and the sound share.
enum MissingCue {
    /// He gives up waiting, 3 seconds after the first poster.
    static let waited = 3.0
    /// Each poster he slaps up: the first one, then the 6 he loses patience with.
    static let smacks = [0.0, 3.0, 3.5, 4.0, 4.5, 5.0, 5.5]
    static let smallPrint = 6.0
    /// The cursor selects the reward and types a better one.
    static let select = 7.5
    static let type = 7.85
    /// The Easter egg: it nearly types "dinner with me", stops, and deletes back to "dinner".
    static let slip = "dinner with m"
    static let slipKey = 0.06
    static let regret = 8.9
    static let deleteKey = 0.04
    static let typeMore = 9.25
    static let typeMoreKey = 0.045
    /// Back out from the small print. He yawns, then sleeps.
    static let back = 10.2
    static let sleep = 10.9
    /// The posters that go up without him. The last one is still in the cursor's hand when he wakes.
    static let helped = [11.0, 12.0, 13.0]
    static let holding = 13.4
    /// The music stops on the drop, and his eyes open.
    static let caught = Music.drop
    static let close = 14.4
    static let turns = 14.75
    static let slinks = 15.3
    static let fall = 16.0
    static let lastLine = 18.0
}

#if PICTURE

let missingLines: [(Double, String)] = [
    (0, "my cat made a\n*missing poster*"), (2, "he waited\n*three seconds*"), (MissingCue.smallPrint, ""),
    (MissingCue.helped[0], "he just\n*won't stop*"), (MissingCue.caught, ""),
    (MissingCue.fall, "he's so\n*embarrassing*"), (MissingCue.lastLine, "if found,\n*please comment*"),
]

// MARK: - The posters

/// A sheet of paper taped to the desktop: the missing poster itself, or a few words as big as they fit.
struct MissingPoster {
    let words: [String]
    let middle: CGPoint
    let size: CGSize
    let angle: Double
    /// Where he is when he slaps it up: the left edge of his window, and how high his feet are in points.
    let cat: CGPoint
    /// Paper colour.
    var paper = 0xFFFDF5
    var isMissing: Bool { words.isEmpty }

    /// Draws it `age` seconds after it went up, `fallen` seconds after it came down, turned by `angle`.
    func draw(age: Double, fallen: Double, seed: Int, t: Double, at place: CGPoint? = nil, ctx: CGContext) {
        let middle = place ?? middle
        let down = max(0, fallen - 0.05 * Double(seed % 5))
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.translateBy(
            x: middle.x + 14 * sin(down * 9 + Double(seed)) * min(1, down * 4), y: middle.y + 900 * down * down)
        ctx.rotate(by: angle + down * (seed % 2 == 0 ? 1.1 : -1.1))
        // The first one hardly swells, so it stays clear of the hook on frame 0.
        let scale = 1 + (isMissing ? 0.04 : 0.22) * exp(-age * 24)
        ctx.scaleBy(x: scale, y: scale)
        let sheet = CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 16, color: CGColor(gray: 0, alpha: 0.45))
        ctx.setFillColor(hexColour(paper))
        ctx.fill(sheet)
        ctx.restoreGState()
        if isMissing { drawMissing(in: sheet, t: t, ctx: ctx) } else { drawWords(in: sheet, ctx: ctx) }
        // The tape, on 2 corners.
        ctx.setFillColor(hexColour(0xF2DFA0, alpha: 0.85))
        for x in [sheet.minX + 6, sheet.maxX - 6] {
            ctx.saveGState()
            ctx.translateBy(x: x, y: sheet.minY + 3)
            ctx.rotate(by: x < 0 ? -0.7 : 0.7)
            ctx.fill(CGRect(x: -13, y: -4.5, width: 26, height: 9))
            ctx.restoreGState()
        }
    }

    /// A line of text centred on x 0, as wide as `width` or as tall as `most`, whichever is smaller.
    private func fit(
        _ text: String, width: Double, most: Double, baseline y: (Double) -> Double, colour: CGColor,
        weight: NSFont.Weight = .black, ctx: CGContext
    ) {
        let size = min(most, 100 * width / SystemText(text, size: 100, weight: weight, colour: colour).width)
        let line = SystemText(text, size: size, weight: weight, colour: colour)
        line.draw(at: CGPoint(x: -line.width / 2, y: y(size)), ctx: ctx)
    }

    private func drawWords(in sheet: CGRect, ctx: CGContext) {
        let row = (sheet.height - 12) / Double(words.count)
        for (i, word) in words.enumerated() {
            let middle = sheet.minY + 7 + (Double(i) + 0.5) * row
            fit(
                word, width: sheet.width - 16, most: row * 1.12, baseline: { middle + $0 * 0.355 },
                colour: hexColour(i == 0 ? 0xD8232A : 0x1C1A1E), ctx: ctx)
        }
    }

    private func drawMissing(in sheet: CGRect, t: Double, ctx: CGContext) {
        let (red, black) = (hexColour(0xD8232A), hexColour(0x1C1A1E))
        func line(_ text: String, _ y: Double, _ most: Double, _ colour: CGColor, _ weight: NSFont.Weight = .black) {
            fit(
                text, width: sheet.width - 14, most: most, baseline: { _ in sheet.minY + y }, colour: colour,
                weight: weight, ctx: ctx)
        }
        line("MISSING", 34, 60, red)
        line("CATGIRL", 57, 24, black)
        let photo = CGRect(x: -49, y: sheet.minY + 63, width: 98, height: 84)
        ctx.saveGState()
        ctx.interpolationQuality = .none
        drawImage(sprite("missing-photo"), in: photo, ctx: ctx)
        ctx.restoreGState()
        let tag = SystemText("PLACEHOLDER", size: 5, weight: .bold, colour: CGColor(gray: 1, alpha: 1))
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.6))
        ctx.fill(CGRect(x: photo.maxX - tag.width - 5, y: photo.minY, width: tag.width + 5, height: 8))
        tag.draw(at: CGPoint(x: photo.maxX - tag.width - 2.5, y: photo.minY + 5.8), ctx: ctx)
        line("last seen: never", 164, 17, black, .heavy)
        let print = missingPrint(t)
        for (i, text) in ["REWARD: " + print.reward, print.more].enumerated() {
            let size = i == 0 ? 7 : 6.6
            let y = sheet.minY + MissingPoster.printTop + 9 * Double(i)
            let words = SystemText(text, size: size, weight: i == 0 ? .bold : .medium, colour: black)
            if print.selected {
                // Everything after "REWARD: ".
                let label = i == 0 ? SystemText("REWARD: ", size: size, weight: .bold, colour: black).width : 0
                ctx.setFillColor(hexColour(0x9CC8FF))
                ctx.fill(CGRect(x: -words.width / 2 + label, y: y - 6.8, width: words.width - label, height: 9))
            }
            words.draw(at: CGPoint(x: -words.width / 2, y: y), ctx: ctx)
        }
    }

    /// The small print's first baseline, below the poster's top edge.
    static let printTop = 177.0
}

/// The small print: what he offers, and then what the cursor thinks sounds better.
func missingPrint(_ t: Double) -> (reward: String, more: String, selected: Bool) {
    func typed(_ text: String, from: Double, every: Double) -> String {
        String(text.prefix(max(0, Int((t - from) / every))))
    }
    guard t >= MissingCue.type else { return ("half a fish", "(he licked it)", t >= MissingCue.select) }
    let deleted = min(7, max(0, Int((t - MissingCue.regret) / MissingCue.deleteKey) + (t >= MissingCue.regret ? 1 : 0)))
    return (
        String(typed(MissingCue.slip, from: MissingCue.type, every: MissingCue.slipKey).dropLast(deleted)),
        typed("(somewhere nice)", from: MissingCue.typeMore, every: MissingCue.typeMoreKey), false
    )
}

/// In the order of `MissingCue.smacks`.
let missingPosters: [MissingPoster] = [
    MissingPoster(
        words: [], middle: CGPoint(x: 255, y: 619), size: CGSize(width: 150, height: 194), angle: 0,
        cat: CGPoint(x: 72, y: 0)),
    MissingPoster(
        words: ["STILL", "MISSING"], middle: CGPoint(x: 118, y: 560), size: CGSize(width: 108, height: 80),
        angle: -0.09, cat: CGPoint(x: 20, y: 130)),
    MissingPoster(
        words: ["STILL", "???"], middle: CGPoint(x: 370, y: 565), size: CGSize(width: 96, height: 84), angle: 0.12,
        cat: CGPoint(x: 262, y: 120), paper: 0xFFF3A8),
    MissingPoster(
        words: ["HELLO"], middle: CGPoint(x: 116, y: 662), size: CGSize(width: 104, height: 52), angle: 0.08,
        cat: CGPoint(x: 10, y: 22), paper: 0xFFD9E2),
    MissingPoster(
        words: ["PSPSPS"], middle: CGPoint(x: 246, y: 490), size: CGSize(width: 136, height: 50), angle: -0.06,
        cat: CGPoint(x: 130, y: 180), paper: 0xD6F2DC),
    MissingPoster(
        words: ["NOT HER"], middle: CGPoint(x: 372, y: 722), size: CGSize(width: 70, height: 32), angle: -0.1,
        cat: CGPoint(x: 244, y: 0)),
    MissingPoster(
        words: ["PLEASE"], middle: CGPoint(x: 364, y: 645), size: CGSize(width: 104, height: 46), angle: -0.07,
        cat: CGPoint(x: 252, y: 48), paper: 0xFFF3A8),
]

/// The cursor's own posters, in the order of `MissingCue.helped`, then the one it is caught with. They are neater
/// than his: straight, and all on white.
let missingHelp: [MissingPoster] = [
    MissingPoster(
        words: ["NO RUSH"], middle: CGPoint(x: 160, y: 512), size: CGSize(width: 136, height: 48), angle: 0, cat: .zero),
    MissingPoster(
        words: ["WE HAVE", "SNACKS"], middle: CGPoint(x: 336, y: 512), size: CGSize(width: 116, height: 72), angle: 0,
        cat: .zero),
    MissingPoster(
        words: ["FREE", "ALL WEEK"], middle: CGPoint(x: 362, y: 606), size: CGSize(width: 128, height: 80), angle: 0,
        cat: .zero),
    MissingPoster(
        words: ["HI"], middle: CGPoint(x: 258, y: 672), size: CGSize(width: 62, height: 48), angle: 0, cat: .zero),
]

func drawMissingPosters(_ t: Double, _ range: Range<Int>, ctx: CGContext) {
    for i in range where t >= MissingCue.smacks[i] {
        missingPosters[i].draw(age: t - MissingCue.smacks[i], fallen: t - MissingCue.fall, seed: i, t: t, ctx: ctx)
    }
}

/// Where the cursor is while it helps, and where it is carrying a poster to, if it has one.
func missingHelping(_ t: Double) -> (cursor: CGPoint, carrying: (poster: Int, at: CGPoint)?) {
    typealias Cue = MissingCue
    let cues = Cue.helped + [Cue.caught + 0.05]
    let grip = CGPoint(x: 14, y: -20)
    func hand(_ i: Int) -> CGPoint {
        let p = missingHelp[i].middle
        return CGPoint(x: p.x + grip.x, y: p.y + grip.y)
    }
    let off = CGPoint(x: 500, y: 600)
    guard let i = cues.firstIndex(where: { t < $0 }) else {
        // Caught, holding the last one. It creeps off with it.
        let away = 110 * clamp01((t - Cue.slinks) / 0.65)
        let at = CGPoint(x: missingHelp[3].middle.x + away, y: missingHelp[3].middle.y)
        return (CGPoint(x: at.x + grip.x, y: at.y + grip.y), (3, at))
    }
    // Off to fetch the next one, then back with it.
    let from = i == 0 ? off : hand(i - 1)
    let start = i == 0 ? cues[0] - 0.45 : cues[i - 1] + 0.1
    let half = i == 0 ? start : lerp(start, cues[i], 0.45)
    if t < half { return (lerp(from, off, easeInOut(clamp01((t - start) / (half - start)))), nil) }
    let at = lerp(
        CGPoint(x: off.x - grip.x, y: off.y - grip.y), missingHelp[i].middle,
        easeInOut(clamp01((t - half) / (cues[i] - half))))
    return (CGPoint(x: at.x + grip.x, y: at.y + grip.y), (i, at))
}

func drawMissingHelp(_ t: Double, ctx: CGContext) {
    for (i, at) in MissingCue.helped.enumerated() where t >= at {
        missingHelp[i].draw(age: .infinity, fallen: t - MissingCue.fall, seed: i + 7, t: t, ctx: ctx)
    }
    if let (i, at) = missingHelping(t).carrying {
        missingHelp[i].draw(age: .infinity, fallen: 0, seed: i, t: t, at: at, ctx: ctx)
    }
}

// MARK: - Benjie

/// Where his window is, and how he is posed, while he puts posters up. Between them he leaps to the next.
func missingSmacking(_ t: Double, into shot: inout Shot) {
    let cues = MissingCue.smacks + [duration]
    let places = missingPosters.map(\.cat) + [missingPosters[0].cat]
    let next = cues.firstIndex { t < $0 - swatHitsAfter } ?? cues.count
    let last = max(0, next - 1)
    // From just after one smack to just before the next one's swing.
    let (from, to) = (places[last], places[min(next, places.count - 1)])
    let end = next < cues.count ? cues[next] - swatHitsAfter : .infinity
    let start = max(cues[last] + 0.12, end - 0.32)
    let u = end.isFinite ? clamp01((t - start) / (end - start)) : 0
    let at = CGPoint(x: lerp(from.x, to.x, easeInOut(u)), y: lerp(from.y, to.y, u))
    let since = t - cues[last]
    // He hangs in the air to hit a high one, then drops back to the Dock if he has time.
    let settle = u > 0 ? 0 : easeIn(clamp01((since - 0.2) / 0.3))
    let height = u > 0 && start > cues[last] + 0.5 ? to.y * easeOut(u) : at.y * (1 - settle)
    shot.catX = at.x
    shot.pose = Pose(eyes: .gaze(1, 0))
    shot.pose.lift = (height / spritePixel).rounded()
    let swat = clipFrame(swatClip.0, swatClip.1, since + swatHitsAfter)
    if let swat {
        shot.pose.animation = "swat-right"
        shot.pose.frame = swat
    } else if u > 0 && from != to {
        shot.pose.animation = "leap"
        shot.pose.flipped = to.x < from.x
    }
}

// MARK: - The scenes

let missingOpening = Camera(x: 236, zoom: 1.5, feet: 1350, below: 90)
/// The whole mess.
let missingWide = Camera(x: 262, zoom: 1.15, feet: 1350, below: 130)
/// The bottom of the poster, with the small print.
let missingClose = Camera(x: 258, zoom: 3.35, middle: 619 - 97 + MissingPoster.printTop + 6)

func missingScene(_ t: Double) -> Shot {
    typealias Cue = MissingCue
    var shot = Shot()
    missingSmacking(t, into: &shot)

    switch t {
    case ..<Cue.waited:
        shot.camera = missingOpening
        shot.camera.zoom += ramp(t, 0.5, 2.5, 0, 0.05)
        shot.camera = Camera.blend(shot.camera, missingWide, easeInOut(clamp01((t - 2.5) / 0.3)))
        if t > 0.6 && t < 2.4 { shot.pose = Pose(eyes: t < 2 ? .gaze(1, -1) : .gaze(0, 0)) }
        if t > 0.8 && t < 2 {
            shot.pose.effects = ["heart"]
            shot.pose.effectsRise = Int((t - 0.8) * 4)
        }
    case ..<Cue.smallPrint: shot.camera = missingWide
    case ..<Cue.back:
        shot.camera = missingClose
        shot.camera.zoom += ramp(t, Cue.smallPrint, Cue.select, -0.25, 0)
        shot.catHidden = true
        if t > Cue.select - 0.5 {
            // Drags across the reward, then gets out of the way to type.
            let print = CGPoint(x: 252, y: 619 - 97 + MissingPoster.printTop - 4)
            shot.cursor = path(
                [
                    Key(Cue.select - 0.5, 340, 730), Key(Cue.select - 0.05, print.x, print.y),
                    Key(Cue.select + 0.25, print.x + 34, print.y + 12), Key(Cue.type + 0.1, 303, 728),
                ], t)
            shot.cursorPress = t > Cue.select - 0.05 && t < Cue.select + 0.25 ? 1 : 0
        }
    case ..<Cue.close:
        // He has lost interest. Somebody has not.
        shot.camera = missingWide
        missingAtHome(&shot)
        if t < Cue.sleep {
            shot.pose = Pose(eyes: .named(t < 10.4 ? "hunting" : "closed"), mouth: t < 10.4 ? nil : "yawn")
            if t < 10.4 { shot.pose.eyes = .gaze(0, 0) }
        } else if t < Cue.caught + 0.15 {
            shot.pose = Pose(animation: "sleep", frame: Int(t) % 2)
            if t < Cue.caught { shot.pose.effects = ["sleep"] }
        } else {
            shot.pose = Pose(eyes: .gaze(0, 0))
        }
    case ..<Cue.fall:
        // The 2 of them, close.
        shot.camera = Camera(x: 200, zoom: 2.3 + ramp(t, Cue.close, Cue.fall, 0, 0.1), middle: 672)
        missingAtHome(&shot)
        shot.pose = Pose(eyes: t < Cue.turns ? .gaze(0, 0) : .gaze(1, 0))
    default:
        shot.camera = Camera.blend(missingWide, missingOpening, easeInOut(clamp01((t - 16.5) / 1.4)))
        if t < duration - swatHitsAfter {
            missingAtHome(&shot)
            shot.pose = Pose(eyes: t < 16.6 ? .gaze(1, 0) : t < 18.6 ? .gaze(0, 0) : .gaze(1, -1))
        }
    }
    for smack in Cue.smacks where t < Cue.smallPrint {
        shot.shake += shake(t, smack, smack == 0 ? 22 : smack == 5 ? 3 : 15)
        shot.camera.zoom += punch(t, smack, 0.07)
    }
    let helping = t >= Cue.helped[0] - 0.45 && t < Cue.fall
    if helping { shot.cursor = missingHelping(t).cursor }

    shot.draw(.desktop) { ctx in
        MacDock.drawGround(ctx: ctx)
        MacDock.draw(ctx: ctx)
        drawMissingPosters(t, 0..<5, ctx: ctx)
        drawMissingPosters(t, 6..<7, ctx: ctx)
    }
    // Hazel sleeps through all of it, with a poster on her.
    shot.add(RowCat(coat: .calico, x: 308, pose: Pose(animation: "sleep", frame: Int(t) % 2)))
    shot.draw(.cats) { ctx in drawMissingPosters(t, 5..<6, ctx: ctx) }
    if t >= Cue.helped[0] - 0.45 {
        // The cursor's posters, over his, but never over him.
        shot.draw(.desktop) { ctx in
            if helping {
                drawMissingHelp(t, ctx: ctx)
            } else {
                for i in 0..<3 {
                    missingHelp[i].draw(age: .infinity, fallen: t - Cue.fall, seed: i + 7, t: t, ctx: ctx)
                }
            }
        }
    }
    return shot
}

/// Where he waits, sleeps and starts again.
func missingAtHome(_ shot: inout Shot) {
    shot.catX = missingPosters[0].cat.x
    shot.pose.lift = 0
}

#endif

#if SOUND

/// The theme, stopped dead when he wakes.
func missingMusic(_ parts: Set<Part>) -> Track {
    let track = music(parts)
    let (from, to) = (MissingCue.caught, MissingCue.fall)
    for i in 0..<track.samples.count {
        let t = Double(i) / sampleRate
        let edge = min(abs(t - from), abs(t - to)) / 0.004
        track.samples[i] *= t >= from && t < to ? 0 : Float(clamp01(edge))
    }
    return track
}

extension Effects {
    func missing() {
        typealias Cue = MissingCue
        // Paper slapped on a wall.
        for (i, at) in Cue.smacks.enumerated() {
            swipe(at, gain: i == 0 ? 1 : 0.7)
            tick(at, gain: 0.7)
            // Gently on Hazel, who is asleep.
            if i != 5 { hussThump(at, i == 0 ? 0.9 : 0.55) }
        }
        pop(0.8, 1.3)
        // The better offer: a drag, then typing.
        click(Cue.select)
        for i in 0..<Cue.slip.count { tick(Cue.type + Cue.slipKey * Double(i + 1), gain: 0.4) }
        for i in 0..<7 { tick(Cue.regret + Cue.deleteKey * Double(i), gain: 0.55) }
        for i in 0..<16 { tick(Cue.typeMore + Cue.typeMoreKey * Double(i + 1), gain: 0.32) }
        sigh(10.4)
        // The cursor's posters go up quietly, so as not to wake him.
        for at in Cue.helped {
            whoosh(at - 0.35, length: 0.35, gain: 0.25)
            click(at)
            tick(at, gain: 0.35)
        }
        // The posters come down.
        for i in 0..<5 { whoosh(Cue.fall + 0.05 * Double(i), length: 0.35, gain: 0.16) }
        // It tiptoes off, a tick at a time.
        for i in 0..<5 { tick(Cue.slinks + 0.1 + 0.14 * Double(i), gain: 0.22) }
    }
}

#endif
