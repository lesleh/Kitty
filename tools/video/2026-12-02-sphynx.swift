// The sphynx video, made 2026-12-02. A guessing game: a mystery cat changes shape one clue at a time, and
// turns out to be the Sphynx.
//
// The cues are for the picture and the sound. The rest is built into one of them: the picture with
// -D PICTURE and the sound with -D SOUND. 2026-12-02-sphynx.sh builds them.

import Foundation
#if PICTURE
import CoreGraphics
#endif

/// A guessing game: a mystery cat changes shape one clue at a time, and turns out to be the Sphynx.
struct SphynxVideo: Video {
    let name = "sphynx"
    #if PICTURE
    func scene(_ t: Double) -> Shot { sphynxScene(t) }
    var captions: [(Double, String)] { sphynxCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.sphynx() }
    #endif
}

/// When things happen in the Sphynx video.
enum SphynxCue {
    /// The mystery cat swats the cursor on the first frame.
    static let swat = 0.0
    /// A new clue every 2 seconds: ears, tail, cold, eyes.
    static let clues = [2.0, 4.0, 6.0, 8.0]
    /// The ears grow a step on each of these beats, then the tail thins on each of the next.
    static let earSteps = [2.5, 3.0, 3.5]
    static let tailSteps = [4.5, 5.0]
    /// The eyes close, then open aqua.
    static let blink = 8.4
    static let aqua = 8.55
    static let lastChance = 10.0
    /// The butt wiggle at the cursor, a shift every 0.12 seconds.
    static let wiggle = 10.6
    /// A drumroll under the music's build, then the reveal on the drop.
    static let drumroll = Music.breakdown
    static let reveal = Music.drop
    static let groom = 15.5
    static let outro = 18.0
    /// The Sphynx turns back into a mystery cat, so the loop starts on the next mystery.
    static let lightsOff = 19.55
}

// MARK: - Picture

#if PICTURE

/// Snow drifting down round the main cat, `age` seconds after it started.
struct Frost: Layer {
    let age: Double
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawFrost(catX: shot.catX, age: age, ctx: ctx) }
}

/// Snow drifting down round the cat, in sprite-sized pixels, fading in.
func drawFrost(catX: Double, age: Double, ctx: CGContext) {
    let snap = { (v: Double) in (v / spritePixel).rounded() * spritePixel }
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.85 * clamp01(age / 0.3)))
    for i in 0..<18 {
        let fall = (age * (40 + 40 * hash(i + 300)) + 200 * hash(i + 400)).truncatingRemainder(dividingBy: 200)
        let x = catX - 20 + 170 * hash(i + 500) + 6 * sin(age * 3 + Double(i))
        let size = hash(i + 600) > 0.7 ? spritePixel * 2 : spritePixel
        ctx.fill(CGRect(x: snap(x), y: snap(ground - 210 + fall), width: size, height: size))
    }
}

/// The silhouette's sprite as the clues go by: the ginger's shape, then bigger ears, then a thinner tail,
/// then the Sphynx's own. The stages have the sitting frames with the tail at rest, up and down.
func clueSprite(_ t: Double, frame: Int) -> String {
    let ears = SphynxCue.earSteps.filter { $0 <= t }.count
    let tail = SphynxCue.tailSteps.filter { $0 <= t }.count
    switch (ears, tail) {
    case (0, _): return "cat-ginger-sit-\(frame)"
    case (_, 0): return "cat-stage-ears-\(ears)-sit-\(frame)"
    case (_, 1): return "cat-stage-tail-1-sit-\(frame)"
    default: return "cat-sphynx-sit-\(frame)"
    }
}

/// 0 to 2 s. A mystery cat in the ginger's shape swats the cursor on the first frame.
func guessHook(_ t: Double) -> Shot {
    var shot = Shot()
    shot.mystery = true
    shot.cursor = path([Key(0, 306, 668), Key(0.2, 352, 596, easeOut), Key(1.2, 380, 610), Key(1.9, 470, 560)], t)
    shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: home)
    if let frame = clipFrame(swatClip.0, swatClip.1, t - SphynxCue.swat + swatHitsAfter) {
        shot.pose = Pose(animation: "swat-right", frame: frame)
    }
    shot.camera.zoom = ramp(t, 0, 2, 2.4, 2.55, { $0 }) + punch(t, SphynxCue.swat, 0.12)
    shot.shake = shake(t, SphynxCue.swat, 22)
    return shot
}

/// 2 to 6 s. The first two clues: the ears grow a step on each beat, then the tail thins and swishes.
func shapeClues(_ t: Double) -> Shot {
    var shot = Shot()
    shot.mystery = true
    let swishing = t >= SphynxCue.clues[1]
    let frame = swishing ? swish[Int((t - SphynxCue.clues[1]) / 0.18) % swish.count] : 0
    let step = (SphynxCue.earSteps + SphynxCue.tailSteps).last(where: { $0 <= t })
    shot.pose = Pose(
        eyes: .gaze(0, 0), lift: step.map { hop(t - $0, height: 3) } ?? 0, sprite: clueSprite(t, frame: frame))
    if let step {
        shot.flash = 0.25 * exp(-(t - step) * 14)
        shot.camera.zoom += punch(t, step, 0.06)
    }
    // Over to the tail for its clue.
    shot.camera.x = home + faceOffset.x + (swishing ? ramp(t, SphynxCue.clues[1], SphynxCue.tailSteps[0], 0, 24) : 0)
    shot.camera.zoom += ramp(t, SphynxCue.clues[0], SphynxCue.clues[2], 0, 0.3, { $0 })
    return shot
}

/// 6 to 8 s. The third clue: it shivers in the snow, looking up at it.
func coldClue(_ t: Double) -> Shot {
    var shot = Shot()
    shot.mystery = true
    shot.pose = Pose(eyes: .gaze(0, -1), offsetX: Int(t * 24) % 2, sprite: "cat-sphynx-sit-0")
    shot.add(Frost(age: t - SphynxCue.clues[2]))
    shot.night = 0.18
    shot.camera.zoom = 2.6 + punch(t, SphynxCue.clues[2], 0.08)
    return shot
}

/// 8 to 10 s. The last clue, close up: the eyes blink, and open aqua.
func eyesClue(_ t: Double) -> Shot {
    var shot = Shot()
    shot.mystery = true
    shot.questionMark = false
    shot.coat = t >= SphynxCue.aqua ? .sphynx : .ginger
    let blinking = t >= SphynxCue.blink && t < SphynxCue.aqua
    shot.pose = Pose(eyes: blinking ? .named("closed") : .gaze(0, 0), sprite: "cat-sphynx-sit-0")
    shot.camera = Camera(
        x: home + faceOffset.x,
        zoom: ramp(t, SphynxCue.clues[3], SphynxCue.lastChance, 3.7, 4.0, { $0 })
            + punch(t, SphynxCue.aqua, 0.25), middle: ground - 80)
    shot.flash = t >= SphynxCue.aqua ? 0.35 * exp(-(t - SphynxCue.aqua) * 10) : 0
    return shot
}

/// 10 to 14 s. Last chance to guess: it wiggles at a parked cursor, then the lights go down for the drumroll.
func lastChance(_ t: Double) -> Shot {
    var shot = Shot()
    shot.mystery = true
    shot.coat = .sphynx
    shot.cursor = path([Key(SphynxCue.lastChance, 30, 560), Key(10.4, 94, 690, easeOut)], t)
    shot.pose = Pose(eyes: .named("hunting"), sprite: "cat-sphynx-sit-\(swish[Int(t / 0.18) % swish.count])")
    if t >= SphynxCue.wiggle { shot.pose.offsetX = Int((t - SphynxCue.wiggle) / 0.12) % 2 == 0 ? -1 : 1 }
    if t < SphynxCue.drumroll {
        shot.camera.zoom = ramp(t, SphynxCue.lastChance, SphynxCue.drumroll, 2.4, 2.7)
    } else {
        shot.night = 0.55
        shot.camera.zoom = ramp(t, SphynxCue.drumroll, SphynxCue.reveal, 2.7, 3.1, easeIn)
        shot.shake = ramp(t, SphynxCue.drumroll, SphynxCue.reveal, 0, 8, easeIn)
    }
    return shot
}

/// 14 to 15.5 s. The reveal on the drop: the Sphynx bursts out of the silhouette in a shower of confetti.
func reveal(_ t: Double) -> Shot {
    var shot = Shot()
    shot.coat = .sphynx
    let since = t - SphynxCue.reveal
    shot.pose = Pose(
        eyes: since < 0.6 ? .named("happy") : .gaze(0, 0), mouth: since < 0.5 ? "open" : nil, effects: ["heart"],
        lift: hop(since, height: 7))
    shot.effectScale = easeOutBack(clamp01(since / 0.2))
    shot.flash = 0.7 * exp(-since * 8)
    shot.night = 0.55 * (1 - clamp01(since / 0.15))
    shot.shake = shake(t, SphynxCue.reveal, 26)
    shot.camera.zoom = 2.5 + punch(t, SphynxCue.reveal, 0.2)
    shot.add(Confetti(at: CGPoint(x: home + faceOffset.x, y: ground - 70), age: since, seed: 3))
    return shot
}

/// 15.5 to 18 s. It grooms, from the app's grooming clip, with no fur to groom.
func sphynxGroom(_ t: Double) -> Shot {
    var shot = Shot()
    shot.coat = .sphynx
    if let frame = clipFrame([0, 1, 0, 1, 0, 1, 2, 3, 2, 3, 2], every: 0.2, t - SphynxCue.groom) {
        shot.pose = Pose(animation: "groom", frame: frame)
    } else {
        shot.pose.eyes = .gaze(0, 0)
    }
    shot.camera.zoom = ramp(t, SphynxCue.groom, SphynxCue.outro, 2.6, 2.9)
    return shot
}

/// 18 to 20 s. A blep and a tail swish, then it turns back into a mystery cat in the ginger's shape, which
/// winds up the swat that starts the loop.
func guessOutro(_ t: Double) -> Shot {
    var shot = Shot()
    shot.coat = .sphynx
    shot.cursor = path([Key(SphynxCue.outro, 600, 615), Key(19.3, 600, 615), Key(19.75, 306, 668, easeOut)], t)
    shot.pose.eyes = t >= 18.85 && t < 19.0 ? .named("closed") : eyes(lookingAt: shot.cursor, catX: home)
    if t >= 18.35 && t < 19.3 { shot.pose.mouth = "tongue" }
    if let frame = clipFrame(swish, every: 0.18, t - 18.6) { shot.pose.frame = frame }
    if t >= SphynxCue.lightsOff {
        shot.mystery = true
        shot.coat = .ginger
        shot.flash = 0.4 * exp(-(t - SphynxCue.lightsOff) * 12)
    }
    if let frame = clipFrame(swatClip.0, swatClip.1, t - duration + swatHitsAfter) {
        shot.pose = Pose(animation: "swat-right", frame: frame)
    }
    return shot
}

func sphynxScene(_ t: Double) -> Shot {
    switch t {
    case ..<SphynxCue.clues[0]: guessHook(t)
    case ..<SphynxCue.clues[2]: shapeClues(t)
    case ..<SphynxCue.clues[3]: coldClue(t)
    case ..<SphynxCue.lastChance: eyesClue(t)
    case ..<SphynxCue.reveal: lastChance(t)
    case ..<SphynxCue.groom: reveal(t)
    case ..<SphynxCue.outro: sphynxGroom(t)
    default: guessOutro(t)
    }
}

let sphynxCaptions: [(Double, String)] = [
    (0.0, "which cat got\n*chosen*??\n~guess before the reveal"),
    (SphynxCue.clues[0], "clue 1:\n*huge ears*"),
    (SphynxCue.clues[1], "clue 2:\n*noodle tail*"),
    (SphynxCue.clues[2], "clue 3:\n*always cold*"),
    (SphynxCue.clues[3], "clue 4:\n*aqua eyes*"),
    (SphynxCue.lastChance, "*last chance*\nto guess"),
    (SphynxCue.drumroll, "it's a..."),
    (SphynxCue.reveal, "*SPHYNX!*"),
    (SphynxCue.groom, "grooming...\n*what exactly?*"),
    (SphynxCue.outro, "which cat\nshould be *next*?"),
]

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// The sphynx video's sound effects.
    func sphynx() {
        swipe(SphynxCue.swat)
        // A chime for each clue, a step higher each time.
        for (at, note) in zip(SphynxCue.clues, [84, 86, 89, 91]) { blip(at, note, gain: 0.12) }
        // The ears stretch up a step at a time, each a little higher.
        for (i, at) in SphynxCue.earSteps.enumerated() {
            let low = 300 * pow(1.25, Double(i))
            track.add(
                at: at, length: 0.16, gain: 0.3, glide(from: low, to: low * 2, over: 0.12) >>> { $0 * exp(-$1 * 14) })
        }
        // The tail thins with a quick downward zip.
        for at in SphynxCue.tailSteps {
            track.add(
                at: at, length: 0.1, gain: 0.25, glide(from: 1800, to: 500, over: 0.08) >>> { $0 * exp(-$1 * 20) })
        }
        // Shivering: a rattle of teeth, and the odd tinkle of falling snow.
        var rattle = Noise(state: seed)
        var rattleFilter = LowPass()
        track.add(at: SphynxCue.clues[2], length: 1.8, gain: 0.5) { u in
            let chatter = 0.5 + 0.5 * sin(2 * .pi * 18 * u)
            return rattleFilter(rattle.next(), cutoff: 1800) * chatter * min(1, u * 8) * min(1, (1.8 - u) * 4)
        }
        for (i, at) in [6.25, 6.75, 7.25, 7.75].enumerated() { blip(at, [96, 100, 98, 103][i], gain: 0.05) }
        sparkle(SphynxCue.aqua)
        for i in 0..<20 { tick(SphynxCue.wiggle + Double(i) * 0.12, gain: 0.1) }
        // The drumroll: hits closer together and louder towards the drop.
        var at = SphynxCue.drumroll
        while at < SphynxCue.reveal - 0.03 {
            let u = (at - SphynxCue.drumroll) / (SphynxCue.reveal - SphynxCue.drumroll)
            tick(at, gain: 0.12 + 0.3 * u)
            at += 0.12 - 0.08 * u
        }
        // The reveal: a whoosh, a burst, a thud and a sparkle.
        whoosh(SphynxCue.reveal - 0.1, length: 0.3, gain: 0.4)
        pop(SphynxCue.reveal, 0.9)
        track.add(
            at: SphynxCue.reveal, length: 0.3, gain: 0.8,
            glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
        sparkle(SphynxCue.reveal + 0.08)
        // Licks while grooming.
        for lick in [0.18, 0.58, 0.98] { tick(SphynxCue.groom + lick, gain: 0.08) }
        sparkle(SphynxCue.outro)
        // Lights off: a low pop as it turns back into a mystery cat.
        pop(SphynxCue.lightsOff, 0.6)
    }
}

#endif
