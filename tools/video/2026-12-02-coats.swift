// The coats video, made 2026-12-02. The four coats, one at a time, ending on a mystery cat and "which colour next?".
// Its shots reuse the cursor video's, from 2026-12-01-cursor.swift, moved in time.
//
// The cues are for the picture and the sound. The rest is built into one of them: the picture with
// -D PICTURE and the sound with -D SOUND. 2026-12-02-coats.sh builds them.

import Foundation
#if PICTURE
import CoreGraphics
#endif

/// The four coats, one at a time, ending on a mystery cat and "which colour next?".
struct CoatsVideo: Video {
    let name = "coats"
    #if PICTURE
    func scene(_ t: Double) -> Shot { coatsScene(t) }
    var captions: [(Double, String)] { coatsCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.coats() }
    #endif
}

/// When things happen in the coat showcase. Its shots reuse the cursor video's, moved in time.
enum CoatCue {
    /// The row of cats bats the cursor along, one swat a beat. The first lands on the first frame.
    static let swats = [0.0, 0.5, 1.0, 1.5]
    static let ginger = 2.0
    static let calico = 4.0
    static let black = 7.0
    /// The black cat's pounce is the cursor video's, a second later.
    static let wiggle = Cue.wiggle + 1
    static let leap = Cue.leap + 1
    static let landing = Cue.landing + 1
    static let tabby = 10.0
    /// The tabby's pats are the cursor video's, 7 seconds later. The last one starts the purr.
    static let pats = Cue.pats.map { $0 + 7 }
    static let lightsOut = Music.breakdown
    static let reveal = Music.drop
    static let guesses = 16.0
    static let mysterySwat = 17.0
    static let outro = 18.0
}

// MARK: - Picture

#if PICTURE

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
    for cat in cats.dropFirst() { shot.add(cat) }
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

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// The coats video's sound effects.
    func coats() {
        for hit in CoatCue.swats { swipe(hit) }
        // A chime as each coat gets its moment, a step higher each time.
        let moments = [CoatCue.ginger, CoatCue.calico, CoatCue.black, CoatCue.tabby]
        for (at, note) in zip(moments, [84, 86, 89, 91]) { blip(at, note, gain: 0.12) }
        zoomies(CoatCue.ginger)
        // Licks while the calico grooms.
        for lick in [0.72, 1.16, 1.6] { tick(CoatCue.calico + lick, gain: 0.08) }
        pounce(wiggle: CoatCue.wiggle, leap: CoatCue.leap, landing: CoatCue.landing)
        for pat in CoatCue.pats { click(pat) }
        for (pat, pitch) in zip(CoatCue.pats, [1, 1.12, 1.26]) { pop(pat, pitch) }
        purr(CoatCue.pats[3])
        sigh(CoatCue.lightsOut + 0.1)
        // The mystery cat hops in on the drop: a whoosh, a low pop and two questioning notes.
        whoosh(CoatCue.reveal, length: 0.25, gain: 0.35)
        pop(CoatCue.reveal, 0.7)
        blip(CoatCue.reveal + 0.3, 81, gain: 0.12)
        blip(CoatCue.reveal + 0.45, 86, gain: 0.12)
        swipe(CoatCue.mysterySwat)
        sparkle(CoatCue.outro)
    }
}

#endif
