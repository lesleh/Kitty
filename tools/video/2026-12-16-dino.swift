// The dino video, made 2026-12-16. Ginger wears a dinosaur onesie on the Dock and stomps, sure he is terrifying,
// while the calico sits beside him, fed up. It is cut to a TikTok sound that is added in TikTok's editor at post
// time, so its own audio is only our sound effects, which play under that sound. Every cue is a frame measured from
// the sound, and the video is as long as one pass of it: he freezes mid-stomp in its silence, and frame 0 is that
// same stomp.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Ginger in a dinosaur onesie, stomping to a TikTok sound, and the calico, unimpressed.
struct DinoVideo: Video {
    let name = "dino"
    let length = DinoCue.length
    #if PICTURE
    func scene(_ t: Double) -> Shot { dinoScene(t) }
    var captions: [(Double, String)] { dinoCaptionLines }
    var pixelCaptions: PixelCaptions? { dinoPixelCaptions }
    #endif
    #if SOUND
    /// No music: the TikTok sound is added in TikTok's editor, and these play under it.
    func addEffects(to effects: Effects) { effects.dinoEffects() }
    #endif
}

/// Every cue, as a frame at 30 fps, measured from the TikTok sound "original sound - M.I.A" (@luckywishes_) in 3 ms
/// windows every 1 ms. Each is the frame nearest an attack, so none is more than 16.7 ms off.
enum DinoCue {
    /// The time of frame `n` at 30 fps.
    static func f(_ n: Int) -> Double { Double(n) / 30 }

    /// 251 frames: the sound repeats every 8.352 seconds, and the end falls in its silence. A little over, so the
    /// frame count rounds down to 251.
    static let length = f(251) + 0.001
    /// The sound says "dinosaur", "dinosaur", a loud "rawr" and 2 quiet ones, then 3 short sounds. Each syllable runs from its
    /// attack to the dip before the next: "di" from the "d" burst, "no" from the nasal, and the long "saur" from the
    /// dip where the "s" is, to where the voice stops.
    static let dinosaurs = [[8..<12, 13..<20, 21..<50], [65..<67, 68..<74, 75..<100]]
    /// The loud rawr from its attack to where the voice stops. It starts as the voice brightens out of the second
    /// "saur", where the original video captions it.
    static let rawr = 101..<131
    /// The quiet rawrs, each a burst, a second burst and a rolled "r", from the attack to where the voice stops.
    static let quietRawrs = [153..<174, 191..<213]
    /// The 3 short sounds at the end, which he mouths too.
    static let babble = [217..<219, 221..<223, 225..<228]
    /// He stomps on the first dinosaur's "di" and "saur", the small sound after it, and the second's "di" and "saur".
    static let openingStomps = [8, 21, 55, 65, 75].map(f)
    /// The cut to his close-up, on the original's own cut, just before the first rawr.
    static let close = f(97)
    /// The cut to her close-up, after the first quiet rawr. She is looking at him, rolls her eyes through the second,
    /// and is fed up by frame 195.
    static let her = f(175)
    static let eyeRoll = f(179)
    static let fedUp = f(195)
    /// In the first shot she turns to watch him on his second stomp, and back to the camera after his fourth.
    static let watch = f(20)
    static let lookBack = f(80)
    /// The cut back to both of them on the second quiet rawr's second burst. He stomps the 3 short sounds.
    static let back = f(201)
    static let closingStomps = [217, 221, 225].map(f)
    /// The sound's silence: he raises a paw for one more stomp and freezes. Her ear flicks once.
    static let freeze = f(235)
    static let endFlick = f(240)
    static let stomps = openingStomps + closingStomps
}

#if PICTURE

// MARK: - Places

/// Ginger sits over the Music icon, which bounces when he stomps. The calico sits to his right. Left edges of their
/// frames.
let dinoGingerX = 39.0
let dinoCalicoX = 150.0
/// The Music icon on the screenshot's Dock, in points.
let dinoMusic = CGRect(x: 78, y: InstallDock.iconTop, width: InstallDock.iconSize, height: InstallDock.iconSize)

/// Both of them, with the Dock above TikTok's caption and username.
let dinoTwoShot = Camera(x: 185, zoom: 1.45, feet: 1060, below: 260)
/// His face, a little left of the middle to keep clear of TikTok's buttons, then a slow push in as he roars.
let dinoClose = Camera(x: dinoGingerX + faceOffset.x + 12, zoom: 3.3, middle: ground - 64)
let dinoCloser = Camera(x: dinoGingerX + faceOffset.x + 11, zoom: 3.6, middle: ground - 66)
/// Her face, placed the same way.
let dinoHerClose = Camera(x: dinoCalicoX + faceOffset.x + 12, zoom: 3.4, middle: ground - 64)

// MARK: - Stomps

/// The stomp before `t`, and the next one, from the whole list.
func dinoStomps(_ t: Double) -> (last: Double?, next: Double?, index: Int) {
    let done = DinoCue.stomps.filter { $0 <= t }
    return (done.last, DinoCue.stomps.first { $0 > t }, done.count)
}

/// How high the Music icon is lifted by the last stomp, in points: one quick hop, cut short when stomps come fast.
/// It is already most of the way up on the stomp's own frame, so the hit shows on that frame.
func dinoIconLift(_ t: Double) -> Double {
    let (last, next, _) = dinoStomps(t)
    guard let last else { return 0 }
    let hop = min(0.18, (next ?? .infinity) - last - 0.01)
    let u = (t - last) / hop
    guard u < 1 else { return 0 }
    return 10 * sin(.pi * (0.25 + 0.75 * u))
}

/// The icon from the screenshot, so it can hop.
let dinoMusicIcon = desktop.cropping(
    to: CGRect(
        x: dinoMusic.minX * pixelsPerPoint, y: dinoMusic.minY * pixelsPerPoint,
        width: dinoMusic.width * pixelsPerPoint, height: dinoMusic.height * pixelsPerPoint))

/// The Music icon redrawn over a patch of plain Dock, so it can hop.
func drawDinoMusic(_ t: Double, ctx: CGContext) {
    guard let strip = installStrip, let icon = dinoMusicIcon else { return }
    ctx.saveGState()
    ctx.interpolationQuality = .high
    drawImage(
        strip,
        in: CGRect(
            x: dinoMusic.minX - 4, y: InstallDock.top - 1, width: dinoMusic.width + 8,
            height: InstallDock.bottom - InstallDock.top + 2), ctx: ctx)
    drawImage(icon, in: dinoMusic.offsetBy(dx: 0, dy: -dinoIconLift(t)), ctx: ctx)
    ctx.restoreGState()
}

// MARK: - The cats

/// His mouth at `t`: wide for the loud rawr, open for each quiet rawr, each syllable of a dinosaur and each short
/// sound, and shut between them.
func dinoMouth(_ t: Double) -> String? {
    let cue = DinoCue.self
    // A hair over, so frame n's own time never rounds down to frame n - 1.
    let frame = Int((t * 30 + 0.001).rounded(.down))
    if cue.rawr.contains(frame) { return "yawn" }
    let open = (cue.dinosaurs.flatMap { $0 } + cue.quietRawrs + cue.babble).contains { $0.contains(frame) }
    return open ? "open" : nil
}

/// Ginger in the onesie. In the two-shots he raises a paw just before each stomp and slams it down on the hit, and
/// he holds a paw up from the freeze to the first stomp after the loop. He mouths every word of the sound, with wide
/// eyes when he roars.
func dinoGinger(_ t: Double) -> Pose {
    let cue = DinoCue.self
    let mouth = dinoMouth(t)
    let roaring = mouth == "yawn"
    func dressed(_ animation: String, _ frame: Int, lift: Double = 0) -> Pose {
        Pose(
            animation: animation, frame: frame, eyes: roaring ? .named("hunting") : .gaze(0, 0), mouth: mouth,
            lift: lift, sprite: "cat-ginger-dino-\(animation)-\(frame)")
    }
    // Sitting up in the close-ups, chest out when he roars.
    if t >= cue.close && t < cue.back { return dressed("sit", 0, lift: roaring ? 1 : 0) }
    if t >= cue.freeze || t < cue.openingStomps[0] { return dressed("knead", 0, lift: 1) }
    let (last, next, index) = dinoStomps(t)
    if let next, let last {
        // Raise the paw for the next stomp, sooner when they are far apart.
        let lead = min(0.1, (next - last) * 0.45)
        if t >= next - lead { return dressed("knead", index % 2, lift: 1) }
    }
    // His tail flicks up, pleased, after each stomp.
    let pleased = last.map { t - $0 < 0.4 } ?? false
    return dressed("sit", pleased ? 1 : 0)
}

/// The calico's eye roll: up from looking at him, across the top and down the far side, 4 frames a step. Then her
/// fed-up look.
let dinoEyeRoll: [Eyes] = [.gaze(-1, -1), .gaze(0, -1), .gaze(1, -1), .gaze(1, 0)]
let dinoEyeRollStep = 4

/// The calico. Fed up at the camera, she turns to watch him stomp, and back. In her close-up she looks at him and
/// rolls her eyes, and she keeps the fed-up look after it to the end, where her ear flicks in the silence.
func dinoCalico(_ t: Double) -> Pose {
    let cue = DinoCue.self
    let atHim = Eyes.gaze(-1, 0)
    var eyes = Eyes.named("fed-up")
    if t >= cue.watch && t < cue.lookBack { eyes = atHim }
    if t >= cue.her && t < cue.back {
        // Whole frames first, so a step never lands a frame late from rounding.
        let step = Int(((t - cue.eyeRoll) * 30).rounded()) / dinoEyeRollStep
        eyes = t < cue.eyeRoll ? atHim : step < dinoEyeRoll.count ? dinoEyeRoll[step] : .named("fed-up")
    }
    let flicking = t >= cue.endFlick && t < cue.endFlick + 0.2
    return Pose(animation: "sit", frame: flicking ? 3 : 0, eyes: eyes)
}

// MARK: - The scene

func dinoCamera(_ t: Double) -> Camera {
    let cue = DinoCue.self
    if t >= cue.close && t < cue.her {
        let u = easeInOut(clamp01((t - cue.close) / (cue.her - cue.close)))
        return Camera(
            x: dinoClose.x, zoom: lerp(dinoClose.zoom, dinoCloser.zoom, u),
            middle: lerp(dinoClose.middle!, dinoCloser.middle!, u))
    }
    if t >= cue.her && t < cue.back { return dinoHerClose }
    return dinoTwoShot
}

func dinoScene(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catX = dinoGingerX
    shot.pose = dinoGinger(t)
    shot.camera = dinoCamera(t)
    let inTwoShot = t < DinoCue.close || t >= DinoCue.back
    if inTwoShot {
        shot.shake = DinoCue.stomps.map { shake(t, $0, 10) }.reduce(0, +)
    }
    shot.draw(.desktop) { ctx in drawDinoMusic(t, ctx: ctx) }
    for (i, stomp) in DinoCue.stomps.enumerated() where t >= stomp && t < stomp + 0.5 && inTwoShot {
        shot.add(Dust(at: CGPoint(x: dinoGingerX + 40, y: ground), age: t - stomp, seed: 40 + i))
        shot.add(Dust(at: CGPoint(x: dinoGingerX + 88, y: ground), age: t - stomp, seed: 60 + i))
    }
    shot.add(RowCat(coat: .calico, x: dinoCalicoX, pose: dinoCalico(t)))
    var look = Look(grade: .day, bloom: 0.15, grain: 0.03)
    // Only the main cat reflects in the Dock's glass, so with 2 cats on it the reflection looks wrong.
    look.reflection = false
    shot.look = look
    return shot
}

// MARK: - Captions

/// The voice's words as it says them: each "DINOSAUR" built up a syllable at a time on the syllables' attacks, the
/// loud rawr, and the quiet rawrs in small letters, each up until the voice stops. Nothing is up on frame 0, before
/// the first "di".
let dinoCaptionLines: [(Double, String)] = {
    let f = DinoCue.f
    var lines: [(Double, String)] = [(0, "")]
    for syllables in DinoCue.dinosaurs {
        lines += zip(syllables, ["*DI*", "*DINO*", "*DINOSAUR*"]).map { (f($0.lowerBound), $1) }
        lines.append((f(syllables[2].upperBound), ""))
    }
    for (rawr, text) in [(DinoCue.rawr, "rawr")] + DinoCue.quietRawrs.map({ ($0, "~rawr") }) {
        lines += [(f(rawr.lowerBound), text), (f(rawr.upperBound), "")]
    }
    return lines.sorted { $0.0 < $1.0 }
}()

/// Each word lands whole on its own frame, with no drop-in, so it is in time with the voice. The stomps jolt it. The
/// kick pulse is for the 120 bpm theme, so it is off.
let dinoPixelCaptions = PixelCaptions(
    dinoCaptionLines, hits: DinoCue.stomps.map { ($0, false) }, impacts: dinoCaptionLines.map(\.0),
    pulseFrom: DinoCue.length + 1, fadeIn: 0, style: .box)

#endif

#if SOUND

extension Effects {
    /// A stomp much too big for him: a deep boom with a tick on top, and the Music icon's pop as it hops.
    func dinoStomp(_ at: Double) {
        track.add(at: at, length: 0.45, gain: 1.1, glide(from: 95, to: 32, over: 0.4) >>> { $0 * exp(-$1 * 7) })
        tick(at, gain: 0.35)
        pop(at + 0.02, 0.7)
    }

    /// Every stomp in the two-shots, a whoosh into each close-up, a swish for her eye roll, her sigh once she is fed
    /// up, and her ear flick in the silence.
    func dinoEffects() {
        let cue = DinoCue.self
        for stomp in cue.stomps { dinoStomp(stomp) }
        whoosh(cue.close - 0.12, length: 0.24, gain: 0.2)
        whoosh(cue.her - 0.12, length: 0.24, gain: 0.2)
        whoosh(cue.eyeRoll, length: cue.fedUp - cue.eyeRoll, gain: 0.1)
        sigh(cue.fedUp)
        tick(cue.endFlick, gain: 0.1)
    }
}

#endif
