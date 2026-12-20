// The date video, made 2026-12-19. Benjie swipes through cats on a dating app, skips 2 and matches with a Siamese. He
// dresses up for the date, and a fish flops in: he got catfished, so he eats it instead. Frame 0 is the wiggle before
// that pounce, with the fish just out of frame, then a rewind to a week earlier.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Benjie's first date: the dating app, the match, the suit and the catfish.
struct DateVideo: Video {
    let name = "date"
    #if PICTURE
    func scene(_ t: Double) -> Shot { dateScene(t) }
    var captions: [(Double, String)] { dateCaptionLines }
    var pixelCaptions: PixelCaptions? { datePixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.date() }
    func musicParts(_ parts: Set<Part>) -> Track { dateMusic(parts) }
    #endif
}

/// Every moment the picture and the sound share, in story time. Story time is video time from 2 seconds to the leap.
enum DateCue {
    /// Frame 0 shows the wiggle from 17 seconds in, then rewinds it.
    static let flashFrom = 17.0
    static let rewind = 1.5
    /// A week earlier, on the app.
    static let phone = 2.0
    /// Each profile comes up out of the phone, and he swipes on it: left, left, then right for the Siamese.
    static let profiles = [2.0, 4.0, 6.0]
    static let swipes = [3.5, 5.5, 8.0]
    /// Heart eyes for the Siamese.
    static let smitten = 6.5
    /// Hops of joy after the match.
    static let hops = [8.5, 9.0, 9.5]
    /// Date night, in the suit.
    static let date = 10.0
    static let looks = 11.0
    /// Wet slaps from off screen, which he takes for footsteps.
    static let slaps = [12.0, 12.5, 13.0, 13.5]
    static let hush = Music.breakdown
    /// The fish lands, and the music stops.
    static let fish = Music.drop
    static let reaction = 14.5
    static let sigh = 15.0
    /// Oh well: his eyes slide to the fish, the colour comes back, and so does the music.
    static let ohWell = 16.0
    static let hungry = 16.25
    static let wiggle = 16.5
    /// The leap, in slow motion to the end.
    static let leap = 18.5
    static let slow = 0.3
    static let end = duration
    /// Each time the fish lands from a flop, on the beat.
    static let flops = Array(stride(from: 14.5, through: 19.5, by: 0.5))
    static let flopHeight = 0.3
    /// The crouch shifts from side to side on every half-beat.
    static let shift = 0.25
}

#if PICTURE

// MARK: - Places

/// Benjie's frame, at the left of the Dock.
let dateCatX = 40.0
/// The profile floats up and to his right, clear of his ears, with its feet this far above the Dock. The phone
/// stands on the Dock under its right side.
let dateProfileX = 110.0
let dateProfileFloat = 125.0
let datePhone = CGRect(x: 170, y: ground - 60, width: 44, height: 60)
/// Where the fish lands, just out of the medium shot.
let dateFishX = 185.0

/// Benjie alone for the flash-forward, high enough that the Dock shows above TikTok's caption. The fish is just off
/// the right edge, so the opening keeps the twist.
let dateMedium = Camera(x: 91, zoom: 2.6, feet: 1350, below: 30)
/// Benjie, the phone and the profile above it, then a push in for the Siamese.
let datePhoneWide = Camera(x: 158, zoom: 1.5, feet: 1450, below: 60)
let datePhonePush = Camera(x: 159, zoom: 1.7, feet: 1450, below: 60)
/// Waiting for his date, then the push in on his face in the hush.
let dateWait = Camera(x: 112, zoom: 1.9, feet: 1380, below: 60)
let dateClose = Camera(x: 116, zoom: 3.0, feet: 1420, below: 60)
/// Benjie and the fish, both inside the area TikTok leaves clear, held from the drop to the end.
let dateWide = Camera(x: 178, zoom: 1.33, feet: 1450, below: 60)

func dateBlend(_ a: Camera, _ b: Camera, _ u: Double) -> Camera {
    Camera(
        x: lerp(a.x, b.x, u), zoom: lerp(a.zoom, b.zoom, u), feet: lerp(a.feet, b.feet, u),
        below: lerp(a.below, b.below, u))
}

// MARK: - Benjie

/// The swat that swipes a profile away, with the paw landing on the swipe.
func dateSwat(_ s: Double) -> Pose? {
    for hit in DateCue.swipes {
        if let frame = clipFrame(swatClip.0, swatClip.1, s - (hit - swatHitsAfter)) {
            return Pose(animation: "swat-right", frame: frame)
        }
    }
    return nil
}

/// Benjie on the app: looking up at each profile, fed up with the second, then heart eyes and hops for the Siamese.
func datePhonePose(_ s: Double) -> Pose {
    let cue = DateCue.self
    if let swat = dateSwat(s) { return swat }
    if s >= cue.smitten {
        let lift = cue.hops.last { s >= $0 }.map { hop(s - $0, height: 5) } ?? hop(s - cue.smitten, height: 3)
        return Pose(animation: "sit", frame: 1, eyes: .named("hearts"), lift: lift)
    }
    let fedUp = s >= cue.profiles[1] + 0.25 && s < cue.profiles[2]
    return Pose(animation: "sit", frame: 0, eyes: fedUp ? .named("fed-up") : .gaze(1, -1))
}

/// Benjie in his suit, from the date to the leap.
func dateSuitPose(_ s: Double) -> Pose {
    let cue = DateCue.self
    func suit(_ frame: Int, _ eyes: Eyes?) -> Pose {
        Pose(animation: "sit", frame: frame, eyes: eyes, sprite: "cat-ginger-suit-sit-\(frame)")
    }
    let flick = cue.slaps.contains { s >= $0 && s < $0 + 0.15 }
    switch s {
    case ..<cue.looks:
        var pose = suit(1, .gaze(0, 0))
        if s >= cue.date + 0.25 { pose.effects = ["heart"] }
        return pose
    case ..<cue.slaps[0]:
        // His tail swishes on the beat while he waits.
        return suit(Int((s - cue.looks) / Score.beat) % 2, .gaze(1, 0))
    case ..<cue.hush: return suit(flick ? 2 : 1, .gaze(1, 0))
    case ..<cue.reaction: return suit(flick ? 2 : 0, .gaze(1, 0))
    case ..<cue.ohWell: return suit(0, .named("fed-up"))
    case ..<cue.hungry: return suit(0, .gaze(1, 0))
    case ..<cue.wiggle: return suit(0, .named("hunting"))
    case ..<cue.leap:
        let frame = Int((s - cue.wiggle) / cue.shift) % 2
        return Pose(animation: "crouch", frame: frame, sprite: "cat-ginger-suit-crouch-\(frame)")
    default:
        let u = clamp01((s - cue.leap) / 0.7)
        return Pose(animation: "leap", lift: 22 * sin(.pi * u), sprite: "cat-ginger-suit-leap-0")
    }
}

func dateBenjie(_ s: Double) -> Pose { s < DateCue.date ? datePhonePose(s) : dateSuitPose(s) }

func dateBenjieX(_ s: Double) -> Double {
    guard s >= DateCue.leap else { return dateCatX }
    return lerp(dateCatX, dateFishX - 50, clamp01((s - DateCue.leap) / 0.7))
}

// MARK: - The fish

/// Where the fish is, how high it is off the Dock in sprite pixels and which frame it shows, or nil before it comes.
/// It arcs in from the right to land on the drop, then flops onto each beat.
func dateFish(_ s: Double) -> (x: Double, lift: Double, frame: Int, flipped: Bool)? {
    let cue = DateCue.self
    let arrive = cue.fish - 0.3
    guard s >= arrive else { return nil }
    if s < cue.fish {
        let u = (s - arrive) / 0.3
        return (lerp(dateFishX + 200, dateFishX, u), 14 * (1 - u) + 24 * u * (1 - u), 1, false)
    }
    let flipped = cue.flops.filter { $0 <= s }.count % 2 == 1
    guard let (k, landing) = cue.flops.enumerated().first(where: { s < $0.1 && s >= $0.1 - cue.flopHeight }) else {
        return (dateFishX, 0, 0, flipped)
    }
    let u = 1 - (landing - s) / cue.flopHeight
    return (dateFishX, 6 * sin(.pi * u), 1 + k % 2, flipped)
}

struct DateFish: Layer {
    let time: Double
    var depth: Depth { .cats }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        guard let fish = dateFish(time) else { return }
        let p = spritePixel
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
        ctx.fill(CGRect(x: fish.x + 2 * p, y: ground - p, width: 14 * p, height: p))
        drawSprite(
            "date-fish-\(fish.frame)", x: fish.x, y: ground - 11 * p - fish.lift * p, flipped: fish.flipped, ctx: ctx)
    }
}

// MARK: - The app

/// The hologram's colour: blue, and pink for the Siamese once he is smitten.
func dateTint(_ index: Int, _ s: Double) -> CGColor {
    let blue = (0.62, 0.82, 1.0)
    let pink = (1.0, 0.5, 0.72)
    let u = index == 2 ? clamp01((s - DateCue.smitten + 0.25) / 0.5) : 0
    return CGColor(
        srgbRed: lerp(blue.0, pink.0, u), green: lerp(blue.1, pink.1, u), blue: lerp(blue.2, pink.2, u), alpha: 1)
}

/// The profile showing at `s`, if any.
func dateShowing(_ s: Double) -> Int? {
    (0..<3).last { s >= DateCue.profiles[$0] && s < DateCue.swipes[$0] }
}

/// The phone on the Dock, the beam of light out of it while a profile is up, and the app's name over the profile.
struct DatePhone: Layer {
    let time: Double
    var depth: Depth { .cats }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        drawSprite("date-phone", x: datePhone.minX, y: datePhone.minY, ctx: ctx)
        guard let index = dateShowing(time) else { return }
        let tint = dateTint(index, time)
        let grow = easeOut(clamp01((time - DateCue.profiles[index]) / 0.25))
        let top = ground - dateProfileFloat
        let beam = CGMutablePath()
        beam.move(to: CGPoint(x: datePhone.minX + 8, y: datePhone.minY + 4))
        beam.addLine(to: CGPoint(x: datePhone.maxX - 8, y: datePhone.minY + 4))
        beam.addLine(to: CGPoint(x: dateProfileX + 108, y: top))
        beam.addLine(to: CGPoint(x: dateProfileX + 20, y: top))
        beam.closeSubpath()
        ctx.saveGState()
        ctx.addPath(beam)
        ctx.clip()
        let light = CGGradient(
            colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
            colors: [tint.copy(alpha: 0.4 * grow)!, tint.copy(alpha: 0.05 * grow)!] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(
            light, start: CGPoint(x: 0, y: datePhone.minY), end: CGPoint(x: 0, y: top), options: [])
        ctx.restoreGState()
        // The app's name, Catnip, in the beam under the profile, clear of the captions.
        let px = 2.0
        let name = "Catnip"
        let x = dateProfileX + 64 - pixelTextWidth(name, px: px) / 2
        ctx.saveGState()
        ctx.setAlpha(grow)
        ctx.setShadow(offset: .zero, blur: 8, color: tint)
        drawPixelText(name, at: CGPoint(x: x, y: top + 6), px: px, colour: pixelCream, ctx: ctx)
        ctx.restoreGState()
    }
}

/// A profile projected out of the phone: a cat drawn in light, with no card and no border. It grows up out of the
/// beam, and flies off left for a no, or right for a yes.
struct DateProfile: Layer {
    let index: Int
    let time: Double
    var depth: Depth { .front }

    var pose: (Coat, Pose) {
        switch index {
        case 0: (.black, Pose(animation: "sit", frame: 0, eyes: .gaze(-1, 0)))
        case 1: (.brownTabby, Pose(animation: "sit", frame: 1, eyes: .gaze(0, 0)))
        default: (.ginger, Pose(animation: "sit", sprite: "date-siamese"))
        }
    }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let grow = clamp01((time - DateCue.profiles[index]) / 0.25)
        let gone = clamp01((time - DateCue.swipes[index]) / 0.4)
        guard grow > 0 && gone < 1 else { return }
        let yes = index == 2
        let tint = dateTint(index, time)
        let base = CGPoint(x: dateProfileX + 64, y: ground - dateProfileFloat)
        let away = easeIn(gone)
        let scaleY = lerp(0.1, 1, easeOutBack(grow))
        let scaleX = lerp(0.6, 1, easeOut(grow))
        ctx.saveGState()
        ctx.translateBy(x: base.x + (yes ? 1 : -1) * 420 * away, y: base.y - 60 * away)
        ctx.rotate(by: (yes ? 1 : -1) * 0.45 * away)
        ctx.scaleBy(x: scaleX, y: scaleY)
        ctx.translateBy(x: -base.x, y: -base.y)
        ctx.setShadow(offset: .zero, blur: 16, color: tint.copy(alpha: 0.9))
        ctx.setAlpha(0.9 * (1 - gone))
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        ctx.saveGState()
        ctx.translateBy(x: 0, y: -dateProfileFloat)
        let (coat, pose) = self.pose
        drawCat(coat: coat, catX: dateProfileX, pose: pose, t: t, ctx: ctx)
        ctx.restoreGState()
        let area = CGRect(x: dateProfileX, y: base.y - 140, width: 128, height: 140)
        // A pale wash, so even the black cat reads as light. The Siamese keeps more of her own colours.
        ctx.setBlendMode(.sourceAtop)
        ctx.setFillColor(tint.copy(alpha: yes ? 0.18 : 0.38)!)
        ctx.fill(area)
        // Scan lines, with a brighter band rolling up through them.
        ctx.setBlendMode(.destinationOut)
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.35))
        for y in stride(from: area.minY, to: area.maxY, by: 3) {
            ctx.fill(CGRect(x: area.minX, y: y, width: area.width, height: 1))
        }
        ctx.setBlendMode(.sourceAtop)
        let band = area.maxY - (time * 70).truncatingRemainder(dividingBy: area.height + 20)
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.18))
        ctx.fill(CGRect(x: area.minX, y: band, width: area.width, height: 6))
        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }
}

/// Hearts bursting out of the Siamese's profile as he swipes right.
struct DateHeartBurst: Layer {
    let at: CGPoint
    let age: Double
    var depth: Depth { .front }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        guard age >= 0 && age < 1 else { return }
        for i in 0..<12 {
            let angle = 2 * .pi * (Double(i) + hash(i * 13)) / 12
            let speed = 130 + 110 * hash(i * 29)
            let x = at.x + cos(angle) * speed * age
            let y = at.y + sin(angle) * speed * age + 160 * age * age
            ctx.saveGState()
            ctx.setAlpha(clamp01((1 - age) / 0.4))
            drawSprite("cat-effect-heart-0", x: x - 14, y: y - 12, scale: 0.8 + 0.5 * hash(i * 7), ctx: ctx)
            ctx.restoreGState()
        }
    }
}

/// Hearts floating up off Benjie from the moment he sees the Siamese until the date.
struct DateFloatingHearts: Layer {
    let time: Double
    var depth: Depth { .front }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let start = DateCue.smitten
        for k in 0..<20 {
            let born = start + Double(k) * 0.35
            let age = time - born
            guard born < DateCue.date - 0.4, age >= 0, age < 1.6 else { continue }
            let u = age / 1.6
            let x = dateCatX + 50 + (hash(k * 7) - 0.5) * 70 + sin(age * 5 + Double(k)) * 8
            let y = ground - 150 - age * 70
            ctx.saveGState()
            ctx.setAlpha(min(clamp01((1 - u) / 0.3), clamp01(age / 0.1)))
            drawSprite("cat-effect-heart-0", x: x, y: y, scale: 0.7 + 0.4 * hash(k), ctx: ctx)
            ctx.restoreGState()
        }
    }
}

// MARK: - Light

/// The date is in ordinary daylight. When the fish lands the colour drains to a flat, cold grey, then flickers back
/// on with "oh well".
let dateCold = Grade(
    gain: (0.94, 1.0, 1.08), lift: (0.02, 0.025, 0.04), saturation: 0.6, contrast: 0.94, exposure: 0.12)
let dateRewound = Grade(
    gain: (1.0, 1.0, 1.04), lift: (0.03, 0.03, 0.05), saturation: 0.35, contrast: 1.1, exposure: 0)

/// How much of the ordinary colour is on: all of it for the date, none for the catfish, then flickering back.
func dateColour(_ s: Double) -> Double {
    let cue = DateCue.self
    if s < cue.fish { return 1 }
    if s < cue.ohWell { return 0 }
    let flicker = [0.0, 1, 0, 0, 1, 0, 1, 1]
    let step = Int((s - cue.ohWell) / 0.06)
    return step < flicker.count ? flicker[step] : 1
}

/// A pink flash over the frame on the match.
struct DateMatchFlash: Layer {
    let age: Double
    var depth: Depth { .screen }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        guard age >= 0 && age < 0.6 else { return }
        ctx.setFillColor(CGColor(srgbRed: 1, green: 0.45, blue: 0.68, alpha: 0.4 * exp(-age * 7)))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    }
}

/// The glitch video's rewind, moved down the frame so its REW mark sits under the caption.
struct DateRewind: Layer {
    let time: Double
    var depth: Depth { .screen }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        ctx.saveGState()
        ctx.translateBy(x: 0, y: 220)
        GlitchRewind(time: time).draw(in: shot, t: t, ctx: ctx)
        ctx.restoreGState()
    }
}

// MARK: - Shots

/// The story at `s` seconds, through `camera`.
func dateStory(_ s: Double, camera: Camera) -> Shot {
    let cue = DateCue.self
    var shot = Shot()
    shot.catX = dateBenjieX(s)
    shot.pose = dateBenjie(s)
    shot.camera = camera
    shot.camera.zoom *= 1 + cue.swipes.map { punch(s, $0, $0 == cue.swipes[2] ? 0.06 : 0.035) }.reduce(0, +)
    shot.shake = shake(s, cue.fish, 18)
    var look = Look(grade: .day, bloom: 0.15, grain: 0.04)

    if s < cue.date {
        shot.add(DatePhone(time: s))
        for i in 0..<3 { shot.add(DateProfile(index: i, time: s)) }
        shot.add(
            DateHeartBurst(at: CGPoint(x: dateProfileX + 64, y: ground - dateProfileFloat - 70), age: s - cue.swipes[2])
        )
        shot.add(DateFloatingHearts(time: s))
        shot.add(DateMatchFlash(age: s - cue.swipes[2]))
    } else {
        shot.add(DateFish(time: s))
        if s >= cue.fish && s < cue.fish + 0.5 {
            shot.add(Dust(at: CGPoint(x: dateFishX + 20, y: ground), age: s - cue.fish, seed: 71))
            shot.add(Dust(at: CGPoint(x: dateFishX + 56, y: ground), age: s - cue.fish, seed: 73))
        }
        var grade = Grade.mix(dateCold, .day, dateColour(s))
        if s >= cue.hush && s < cue.fish { grade.exposure -= 0.35 * easeIn(clamp01(s - cue.hush)) }
        look.grade = grade
        look.vignette = s >= cue.hush && s < cue.fish ? lerp(1.3, 2, clamp01(s - cue.hush)) : 1
    }
    shot.look = look
    return shot
}

func dateScene(_ t: Double) -> Shot {
    let cue = DateCue.self
    if t < cue.rewind { return dateStory(cue.flashFrom + t, camera: dateMedium) }
    if t < cue.phone {
        // The rewind: the wiggle runs backwards, faster and faster, under a tracking band.
        let u = easeIn((t - cue.rewind) / (cue.phone - cue.rewind))
        var shot = dateStory(lerp(cue.flashFrom + cue.rewind, cue.flashFrom, u), camera: dateMedium)
        shot.add(DateRewind(time: t))
        shot.look?.grade = dateRewound
        return shot
    }
    switch t {
    case ..<cue.profiles[2]: return dateStory(t, camera: datePhoneWide)
    case ..<cue.date:
        let u = easeInOut(clamp01((t - cue.profiles[2]) / 1.5))
        return dateStory(t, camera: dateBlend(datePhoneWide, datePhonePush, u))
    case ..<cue.hush: return dateStory(t, camera: dateWait)
    case ..<cue.fish: return dateStory(t, camera: dateBlend(dateWait, dateClose, easeIn(clamp01(t - cue.hush))))
    case ..<cue.leap: return dateStory(t, camera: dateWide)
    default: return dateStory(cue.leap + (t - cue.leap) * cue.slow, camera: dateWide)
    }
}

// MARK: - Captions

let dateCaptionLines: [(Double, String)] = [
    (0, "Benjie's *first date*"),
    (DateCue.phone, "*one week* earlier"),
    // Nothing over the Siamese, so she has the frame to herself.
    (DateCue.profiles[2], ""),
    (DateCue.swipes[2], "it's a *match*"),
    (DateCue.date, "*date night*"),
    (DateCue.hush, ""),
    (DateCue.fish, "Benjie got\n*catfished*"),
    (DateCue.ohWell, "oh well.\n~at least *dinner's sorted*"),
    // Nothing, so the last line squashes out before the cut back to frame 0.
    (DateCue.end - 0.25, ""),
]

/// The swipes, the slaps, the landing and the flops knock the captions about.
let dateHits: [(at: Double, big: Bool)] =
    [(DateCue.swipes[0], false), (DateCue.swipes[1], false), (DateCue.swipes[2], true), (DateCue.fish, true)]
    + DateCue.slaps.map { ($0, false) }

/// The match and the catfish land with an impact. The music is silent from the drop until "oh well", so the kick
/// pulse waits for it.
let datePixelCaptions = PixelCaptions(
    dateCaptionLines, hits: dateHits, impacts: [DateCue.swipes[2], DateCue.fish], pulseFrom: DateCue.ohWell, style: .box
)

#endif

// MARK: - Sound

#if SOUND

/// Where the music plays from at `t`, or nil where it is silent: rewound with the picture, then stopped dead by the
/// catfish until "oh well".
func dateMusicRead(_ t: Double) -> Double? {
    let cue = DateCue.self
    switch t {
    case ..<cue.rewind: return t
    case ..<cue.phone: return cue.rewind - (t - cue.rewind) * 3
    case ..<cue.fish: return t
    case ..<cue.ohWell: return nil
    default: return t
    }
}

func dateMusic(_ parts: Set<Part>) -> Track {
    let source = music(parts)
    let out = Track(seconds: duration)
    let cue = DateCue.self
    let cuts = [cue.rewind, cue.phone, cue.fish, cue.ohWell]
    for i in 0..<out.samples.count {
        let t = Double(i) / sampleRate
        guard let read = dateMusicRead(t) else { continue }
        let position = read * sampleRate
        let j = Int(position.rounded(.down))
        guard j >= 0 && j + 1 < source.samples.count else { continue }
        let f = position - Double(j)
        let x = Double(source.samples[j]) * (1 - f) + Double(source.samples[j + 1]) * f
        // A few milliseconds' fade either side of each cut, so the jumps do not click.
        let edge = cuts.map { clamp01(abs(t - $0) / 0.004) }.min() ?? 1
        out.samples[i] = Float(x * edge)
    }
    return out
}

extension Effects {
    /// The wiggles, the rewind, the app's chimes and swipes, the match, the slaps off screen, the landing and its
    /// record scratch, the flops, his sigh and the slow leap.
    func date() {
        let cue = DateCue.self
        // The crouch shifting in the flash-forward and before the leap.
        for k in 0..<6 { tick(Double(k) * cue.shift, gain: 0.14) }
        for k in 0..<8 { tick(cue.wiggle + Double(k) * cue.shift, gain: 0.14) }
        glitchRewind(cue.rewind, length: cue.phone - cue.rewind)
        for at in cue.profiles { dateChime(at) }
        for (i, hit) in cue.swipes.enumerated() {
            swipe(hit, gain: 0.45)
            if i < 2 { dateNope(hit + 0.05) }
        }
        sparkle(cue.smitten)
        dateMatch(cue.swipes[2])
        for at in cue.hops { datePop(at, 1.2) }
        sparkle(cue.date)
        for (i, at) in cue.slaps.enumerated() { dateSlap(at, gain: 0.25 + 0.12 * Double(i)) }
        dateSlap(cue.fish, gain: 0.8)
        dateScratch(cue.fish)
        // The flops, heard off screen too, and in the flash-forward.
        for at in cue.flops where at < cue.leap { dateSlap(at, gain: 0.3) }
        for at in cue.flops where at >= cue.flashFrom && at < cue.flashFrom + cue.rewind {
            dateSlap(at - cue.flashFrom, gain: 0.3)
        }
        sigh(cue.sigh)
        whoosh(cue.leap, length: cue.end - cue.leap, gain: 0.3)
    }

    /// A profile coming up: 2 quick bright notes.
    func dateChime(_ at: Double) {
        blip(at, 84, gain: 0.1)
        blip(at + 0.07, 91, gain: 0.1)
    }

    /// A swipe left: 2 low notes, falling.
    func dateNope(_ at: Double) {
        blip(at, 52, gain: 0.14)
        blip(at + 0.08, 47, gain: 0.14)
    }

    /// A match: a rising run, a pop and a sparkle.
    func dateMatch(_ at: Double) {
        for (i, note) in [72, 76, 79, 84].enumerated() { blip(at + Double(i) * 0.06, note, gain: 0.08) }
        datePop(at, 1.5)
        sparkle(at + 0.25)
    }

    /// The shared pop, quieter, so it does not stand far above the music.
    func datePop(_ at: Double, _ pitch: Double) {
        track.add(
            at: at, length: 0.14, gain: 0.22,
            glide(from: 520 * pitch, to: 1350 * pitch, over: 0.07) >>> { $0 * exp(-$1 * 22) })
    }

    /// A wet fish hitting the Dock: a splat of noise and a low thump.
    func dateSlap(_ at: Double, gain: Double) {
        var noise = Noise(state: seed &+ 503)
        var filter = LowPass()
        track.add(at: at, length: 0.12, gain: 0.6 * gain) { u in
            filter(noise.next(), cutoff: 2400 * exp(-u * 20) + 300) * exp(-u * 35)
        }
        track.add(
            at: at, length: 0.15, gain: 0.5 * gain, glide(from: 180, to: 70, over: 0.1) >>> { $0 * exp(-$1 * 30) })
    }

    /// A record scratch: a gritty squeal that climbs, then falls away.
    func dateScratch(_ at: Double) {
        var noise = Noise(state: seed &+ 509)
        var filter = LowPass()
        var phase = 0.0
        let length = 0.32
        track.add(at: at, length: length, gain: 0.35) { u in
            let v = u / length
            let f = v < 0.4 ? lerp(300, 1500, v / 0.4) : lerp(1500, 150, (v - 0.4) / 0.6)
            phase += f / sampleRate
            let grit = filter(noise.next(), cutoff: f * 3)
            return (0.5 * triangle(phase) + 0.8 * grit) * min(1, u / 0.01) * (1 - v)
        }
    }
}

#endif
