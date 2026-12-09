// The cursor video, made 2026-12-01. The cat versus the cursor: swats, pats, a pounce, zoomies and a nap.
//
// The cues are for the picture and the sound. The rest is built into one of them: the picture with
// -D PICTURE and the sound with -D SOUND. 2026-12-01-cursor.sh builds them.

import Foundation
#if PICTURE
import CoreGraphics
#endif

/// The cat versus the cursor: swats, pats, a pounce, zoomies and a nap.
struct CursorVideo: Video {
    let name = "cursor"
    #if PICTURE
    func scene(_ t: Double) -> Shot { cursorScene(t) }
    var captions: [(Double, String)] { cursorCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.cursor() }
    #endif
}

/// When things happen, in seconds from the start. The picture and the sound both use these, so they stay in time.
enum Cue {
    /// The moments the cat's paw hits the cursor. The first is on the first frame.
    static let swats = [0.0, 2.0]
    /// The flash-forward: a glimpse of a later moment starts at each of these times.
    static let glimpses = [0.5, 0.75, 1.0, 1.25]
    /// The story picks up again after the flash-forward.
    static let story = 1.5
    /// Clicks on the cat's head. The last one starts the purr.
    static let pats = [3.5, 4.5, 4.75, 5.0]
    /// The crouch before the pounce, shifting side to side every 0.12 seconds, 6 times.
    static let wiggle = 6.88
    static let leap = 7.6
    static let landing = 8.5
    static let zoomies = 9.0
    static let groom = 11.0
    static let nap = Music.breakdown
    static let wake = Music.drop
    static let coats = 16.0
    static let outro = 18.0
}

// MARK: - Picture

#if PICTURE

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
        (pounce, 7.95, 0.6), (zoomies, 9.8, 1), (pat, Cue.pats[0], 1), (coats, Cue.coats + 0.25, 1),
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
func coats(_ t: Double) -> Shot {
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

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// The cursor video's sound effects.
    func cursor() {
        for hit in Cue.swats { swipe(hit) }
        // The flash-forward: a quick whoosh into each glimpse, the pat's click and heart, and a coat blip.
        for at in Cue.glimpses { whoosh(at - 0.06, length: 0.16, gain: 0.3) }
        click(Cue.glimpses[2])
        pop(Cue.glimpses[2])
        blip(Cue.glimpses[3], 89)
        for pat in Cue.pats { click(pat) }
        // The hearts, each pop a little higher.
        for (pat, pitch) in zip(Cue.pats, [1, 1.12, 1.26]) { pop(pat, pitch) }
        purr(Cue.pats[3])
        pounce(wiggle: Cue.wiggle, leap: Cue.leap, landing: Cue.landing)
        zoomies(Cue.zoomies)
        // Licks while grooming.
        for at in [11.18, 11.54, 11.9] { tick(at, gain: 0.08) }
        whoosh(Cue.wake, length: 0.25, gain: 0.35)
        sigh(14.1)
        let scale = [77, 79, 81, 84, 86, 89, 91, 93]
        for (i, note) in scale.enumerated() { blip(Cue.coats + Double(i) * 0.25, note) }
        sparkle(Cue.outro)
    }
}

#endif
