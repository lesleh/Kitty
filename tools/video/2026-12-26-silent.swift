// The Tiny Train, a silent film made 2026-12-26. The mouse ties the calico to the track and sends a runaway train at
// her while Benjie fusses over being a hero. The train is tiny. The agreed story and staging are in plans/silent.md,
// the soundtrack in sound/silent.swift and the cast in stages/silent.py.
//
// It is drawn in colour on a 1080 x 810 strip, then turned sepia and worn a pixel at a time. A place in the film is in
// strip pixels of its widest shot, x across and y down, where a sprite pixel is 9 of them.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// The mouse, the calico, Benjie and a very small train.
struct SilentVideo: Video {
    let name = "silent"
    let length = SilentCue.end
    #if PICTURE
    func scene(_ t: Double) -> Shot { silentScene(t) }
    /// Its words are on title cards, which are shots of their own.
    var captions: [(Double, String)] { [] }
    #endif
    #if SOUND
    /// The whole soundtrack is the music: the piano, the projector and the clockwork.
    func addEffects(to effects: Effects) {}
    func musicParts(_ parts: Set<Part>) -> Track { SilentFilmMusic().musicParts(parts) }
    func soundtrack() -> Track { SilentFilmMusic().soundtrack() }
    #endif
}

/// When things happen in the silent film, in seconds, so the picture and the piano share them. The plan is in
/// plans/silent.md.
enum SilentCue {
    static let rewind = 2.0
    static let sneak = 3.5
    static let heroCard = 6.0
    static let hero = 7.5
    static let montage = 11.5
    static let closeUp = 13.5
    static let reveal = 15.0
    static let bump = 15.5
    static let scurry = 18.0
    static let pose = 19.5
    /// She gives Benjie the look she gave the train.
    static let look = 21.7
    /// The card that gives Benjie the credit, and its second line, which takes it back.
    static let credit = 22.5
    static let accordingTo = 23.5
    static let theEnd = 25.0
    static let end = 27.5
    /// Each click of the train's key, from the reveal on: steady, then slower and slower until it stops. The key turns
    /// one frame on each.
    static let clicks: [Double] = {
        var times: [Double] = []
        var at = reveal + 0.06
        var gap = 0.12
        while at < 17.5 {
            times.append(at)
            at += gap
            if at > bump + 0.4 { gap *= 1.22 }
        }
        return times
    }()
}

#if PICTURE

// MARK: - The stage

enum SilentStage {
    static let size = CGSize(width: 1080, height: 810)
    /// Where the strip sits in the video's frame.
    static let top = 555.0
    /// The rail everyone sits on.
    static let ground = 738.0
    /// Strip pixels to a sprite pixel, and to a point of the desktop, in the widest shot.
    static let pixel = 9.0
    static let desktop = 2.7

    // Each sprite's left edge in the wide shots.
    static let calico = 504.0
    static let mouse = 868.0
    /// The train where it stops, its nose against her.
    static let train = 372.0
    /// Benjie where he lands, a paw on the cab's roof.
    static let benjie = 112.0
}

/// What the camera sees of the stage: the place in the middle of the strip, and how close it is.
struct SilentCamera {
    var x = 540.0
    var y = 405.0
    var zoom = 1.0
    /// A medium or close shot, with the rail near the bottom of the strip as it is in the widest.
    static func low(_ x: Double, _ zoom: Double, rail: Double = 738) -> SilentCamera {
        SilentCamera(x: x, y: SilentStage.ground - (rail - 405) / zoom, zoom: zoom)
    }
}

/// Draws a sprite with its feet on the rail, `up` strip pixels above it, squashed by `squash` towards the ground.
func silentPut(
    _ name: String, x: Double, up: Double = 0, flipped: Bool = false, squash: Double = 1, ctx: CGContext
) {
    let image = sprite("silent-\(name)")
    let w = Double(image.width) * SilentStage.pixel
    let h = Double(image.height) * SilentStage.pixel * squash
    ctx.saveGState()
    ctx.interpolationQuality = .none
    drawImage(image, in: CGRect(x: x, y: SilentStage.ground - up - h, width: w, height: h), flipped: flipped, ctx: ctx)
    ctx.restoreGState()
}

/// The track: a rail on ties, from x0 to x1, with its top at y. `unit` is a sprite pixel, and `scroll` how far it has
/// slid to the left.
func silentTrack(y: Double, from x0: Double, to x1: Double, unit: Double, scroll: Double = 0, ctx: CGContext) {
    ctx.setFillColor(CGColor(gray: 0.12, alpha: 1))
    let pitch = unit * 5
    var x = x0 - pitch - (scroll + x0).truncatingRemainder(dividingBy: pitch)
    while x < x1 {
        ctx.fill(CGRect(x: x, y: y + unit * 0.75, width: unit * 3.2, height: unit * 1.3))
        x += pitch
    }
    ctx.fill(CGRect(x: x0, y: y, width: x1 - x0, height: unit))
    ctx.setFillColor(CGColor(gray: 0.86, alpha: 1))
    ctx.fill(CGRect(x: x0, y: y - unit * 0.1, width: x1 - x0, height: unit * 0.4))
}

/// The Dock, the lake and the track, with `cast` drawn on them, through a camera.
func silentWorld(_ camera: SilentCamera, ctx: CGContext, cast: () -> Void) {
    let s = SilentStage.self
    ctx.saveGState()
    ctx.translateBy(x: s.size.width / 2, y: s.size.height / 2)
    ctx.scaleBy(x: camera.zoom, y: camera.zoom)
    ctx.translateBy(x: -camera.x, y: -camera.y)
    ctx.interpolationQuality = .high
    let size = CGSize(
        width: Double(desktop.width) / pixelsPerPoint * s.desktop,
        height: Double(desktop.height) / pixelsPerPoint * s.desktop)
    let top = s.ground - ground * s.desktop
    drawImage(desktop, in: CGRect(origin: CGPoint(x: 0, y: top), size: size), ctx: ctx)
    // The lake carries on past the screenshot's left edge, for the snap back from the train.
    drawImage(desktop, in: CGRect(origin: CGPoint(x: -size.width, y: top), size: size), flipped: true, ctx: ctx)
    silentTrack(y: s.ground, from: -600, to: 1600, unit: s.pixel, ctx: ctx)
    cast()
    ctx.restoreGState()
}

/// The train's light: a glow at a place on the strip that whites out what is near it.
func silentGlow(at centre: CGPoint, radius: Double, strength: Double, ctx: CGContext) {
    guard strength > 0 else { return }
    let glow = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [
            CGColor(gray: 1, alpha: min(1, strength)), CGColor(gray: 1, alpha: min(1, strength) * 0.4),
            CGColor(gray: 1, alpha: 0),
        ] as CFArray, locations: [0, 0.35, 1])!
    ctx.saveGState()
    ctx.setBlendMode(.screen)
    ctx.drawRadialGradient(glow, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: radius, options: [])
    ctx.restoreGState()
}

/// Soft square puffs, drifting up and away to `direction` from where they began.
func silentPuffs(_ since: Double, x: Double, up: Double = 0, direction: Double, ctx: CGContext) {
    guard since >= 0, since < 0.5 else { return }
    let p = SilentStage.pixel
    ctx.setFillColor(CGColor(gray: 0.95, alpha: 0.8 * (1 - since / 0.5)))
    for i in 0..<4 {
        let far = easeOut(since / 0.5) * (4 + 3 * hash(i + 3)) * p
        let size = p * (i % 2 == 0 ? 2 : 1)
        let y = SilentStage.ground - up - Double(i) * p * 0.8 - far * 0.35 - size
        ctx.fill(CGRect(x: x + direction * far, y: y, width: size, height: size))
    }
}

/// A 4-pointed glint, as on polished brass.
func silentGlint(_ since: Double, at centre: CGPoint, ctx: CGContext) {
    guard since >= 0, since < 0.45 else { return }
    let p = SilentStage.pixel
    let arm = sin(.pi * since / 0.45) * 5 * p
    ctx.setFillColor(CGColor(gray: 1, alpha: 1))
    ctx.fill(CGRect(x: centre.x - arm, y: centre.y - p / 2, width: arm * 2, height: p))
    ctx.fill(CGRect(x: centre.x - p / 2, y: centre.y - arm, width: p, height: arm * 2))
    ctx.fill(CGRect(x: centre.x - p, y: centre.y - p, width: 2 * p, height: 2 * p))
}

/// A picture that changes between `count` drawings, `rate` times a second.
func silentStep(_ t: Double, _ rate: Double, _ count: Int = 2) -> Int { Int(max(0, t) * rate + 0.001) % count }

// MARK: - The shots

/// The runaway train, close and low, with nothing beside it to show its size. `u` runs from 0, where it fills the
/// frame, to 1, where its lamp does.
func silentTrainClose(_ t: Double, _ u: Double, ctx: CGContext) {
    let unit = 44 * pow(3.2, u * u)
    let jolt = Double(Int(t * 24))
    let lamp = CGPoint(
        x: 915 - 330 * u * u + 7 * (hash(Int(jolt)) - 0.5), y: 425 - 10 * u + 9 * (hash(Int(jolt) + 50) - 0.5))
    let rail = lamp.y + 7 * unit
    // The lake, a blur going by.
    ctx.interpolationQuality = .low
    let scroll = (t * 1500).truncatingRemainder(dividingBy: 2200)
    drawImage(desktop, in: CGRect(x: -scroll, y: -3750, width: 1144 * 4.2, height: 1684 * 2.9), ctx: ctx)
    ctx.setFillColor(CGColor(gray: 0.1, alpha: 0.45))
    ctx.fill(CGRect(origin: .zero, size: SilentStage.size))
    ctx.setFillColor(CGColor(gray: 0.9, alpha: 0.28))
    for i in 0..<14 {
        let speed = 2600 + 1600 * hash(i + 20)
        let x = 1500 - (t * speed + 2400 * hash(i)).truncatingRemainder(dividingBy: 2400)
        ctx.fill(CGRect(x: x, y: 40 + 640 * hash(i + 40), width: 260 + 300 * hash(i + 60), height: 6))
    }
    silentTrack(y: rail, from: 0, to: 1080, unit: unit, scroll: t * 2600, ctx: ctx)
    // Steam streams back from the funnel, 4.5 sprite pixels behind the lamp.
    for i in 0..<9 {
        let age = (t * 1.9 + Double(i) / 9).truncatingRemainder(dividingBy: 1)
        let size = unit * (2 + 5 * age)
        ctx.setFillColor(CGColor(gray: 0.93, alpha: 0.75 * (1 - age)))
        ctx.fill(
            CGRect(
                x: lamp.x - 5 * unit - age * 15 * unit - size / 2,
                y: lamp.y - 8.5 * unit - (sin(age * 3) * 2 + hash(i) * 2) * unit - size / 2, width: size, height: size))
    }
    let image = sprite("silent-train-\(silentStep(t, 14))")
    ctx.interpolationQuality = .none
    drawImage(
        image, in: CGRect(x: lamp.x - 21 * unit, y: rail - 15 * unit, width: 22 * unit, height: 15 * unit), ctx: ctx)
    silentGlow(at: lamp, radius: 260 + 1500 * u * u * u, strength: 0.75 + 0.5 * u, ctx: ctx)
}

/// Her face as the light grows on it. She has seen better trains.
func silentFace(_ t: Double, light: Double, zoom: Double, blink: Double, ctx: CGContext) {
    let shut = t >= blink && t < blink + 0.13
    silentWorld(.low(SilentStage.calico + 150, zoom, rail: 405 + zoom * 235), ctx: ctx) {
        silentPut(shut ? "calico-blink" : "calico-tied", x: SilentStage.calico, ctx: ctx)
    }
    silentGlow(at: CGPoint(x: -120, y: 430), radius: 500 + 1000 * light, strength: 0.35 + 0.65 * light, ctx: ctx)
}

func silentOpening(_ t: Double, ctx: CGContext) {
    if t < 1.05 {
        silentTrainClose(t, 0.75 * t / 1.05, ctx: ctx)
    } else {
        silentFace(t, light: (t - 1.05) / 0.95, zoom: 2.3, blink: 1.45, ctx: ctx)
    }
}

/// The mouse creeps in from the right, winds string round her, and runs off to start the train. She lets him.
func silentSneak(_ t: Double, ctx: CGContext) {
    let at = t - SilentCue.sneak
    let her = SilentStage.calico
    let circling = 1.5
    let tied = 2.0
    let dash = 2.28
    silentWorld(.low(690, 1.3), ctx: ctx) {
        // Round her once each half second, in front on the way left and behind on the way back.
        let angle = (at - circling) / (tied - circling) * 4 * Double.pi
        let round = at >= circling && at < tied
        let runner = "mouse-run-\(silentStep(at, 16))"
        let x = her + 110 + 210 * cos(angle)
        if round, sin(angle) < 0 { silentPut(runner, x: x, up: 12, ctx: ctx) }

        // The first time round leaves the lower loop on her, and the second the upper.
        let blink = (at >= 0.95 && at < 1.08) || (at >= 2.12 && at < 2.25)
        if at < circling + 0.25 {
            silentPut("calico", x: her, ctx: ctx)
        } else if at < tied {
            silentPut("calico", x: her, ctx: ctx)
            ctx.saveGState()
            ctx.clip(to: CGRect(x: her, y: SilentStage.ground - 8.0 * 9, width: 288, height: 72))
            silentPut("calico-tied", x: her, ctx: ctx)
            ctx.restoreGState()
        } else {
            silentPut(blink ? "calico-blink" : "calico-tied", x: her, ctx: ctx)
        }

        if at < 1.25 {
            // A step on each note of the tiptoe, with a wait on each.
            let step = floor(at / 0.25)
            let move = step + easeOut(clamp01((at / 0.25 - step) / 0.45))
            let foot = Int(step) % 2
            let up = 9 * sin(.pi * clamp01((at / 0.25 - step) / 0.45))
            silentPut("mouse-sneak-\(foot)", x: 1130 - 62 * move, up: up, ctx: ctx)
        } else if at < circling {
            silentPut("mouse-rub-\(silentStep(at, 10))", x: 820, ctx: ctx)
        } else if round {
            if sin(angle) >= 0 { silentPut(runner, x: x, flipped: true, ctx: ctx) }
        } else if at < dash {
            silentPut("mouse-tie-\(silentStep(at, 11))", x: 800, ctx: ctx)
        } else {
            let gone = at - dash
            silentPut("mouse-flee-\(silentStep(at, 18))", x: 790 - 3300 * gone, flipped: true, ctx: ctx)
            silentPuffs(gone, x: 850, direction: 1, ctx: ctx)
        }
    }
}

/// The hero strides in, and has a lot to see to before he can save anybody.
func silentHero(_ t: Double, ctx: CGContext) {
    let at = t - SilentCue.hero
    let stop = 1.0
    let x = 185.0
    // The rail hums as the train gets nearer.
    let hum = at > 2.4 ? (hash(Int(t * 24)) - 0.5) * 5 * (at - 2.4) / 1.6 : 0
    silentWorld(.low(340, 1.6), ctx: ctx) {
        if at < stop {
            silentPut("benjie-walk-\(silentStep(at, 8, 4))", x: ramp(at, 0, stop, -290, x, { $0 }), ctx: ctx)
            return
        }
        let name: String
        switch at {
        case ..<1.2: name = "benjie"
        case ..<2.1: name = "benjie-polish-\(silentStep(at, 7))"
        case ..<2.4: name = "benjie-happy"
        case ..<2.95: name = "benjie-hat-\(silentStep(at - 2.4, 5.5))"
        case ..<3.1: name = "benjie-bow-0"
        case ..<3.65: name = "benjie-bow-1"
        case ..<3.75: name = "benjie-bow-0"
        default: name = "benjie-happy"
        }
        silentPut(name, x: x, up: abs(hum), ctx: ctx)
        silentGlint(at - 2.08, at: CGPoint(x: x + 21 * 9, y: SilentStage.ground - 21.5 * 9), ctx: ctx)
    }
    let light = clamp01((at - 1.0) / 3)
    silentGlow(at: CGPoint(x: -160, y: 520), radius: 420 + 900 * light, strength: 0.9 * light, ctx: ctx)
}

/// Cuts that get faster and closer: the wheels, the mouse, Benjie, her face, and round again.
func silentMontage(_ t: Double, ctx: CGContext) {
    let cuts = [0, 0.5, 0.9, 1.25, 1.5, 1.65, 1.78, 1.9]
    let at = t - SilentCue.montage
    let index = cuts.lastIndex { $0 <= at + 0.001 } ?? 0
    let again = index >= 4
    let since = at - cuts[index]
    switch index % 4 {
    case 0:
        // Down among the wheels.
        ctx.saveGState()
        let close = (again ? 2.3 : 1.55) + 0.25 * since
        ctx.translateBy(x: 540, y: 760)
        ctx.scaleBy(x: close, y: close)
        ctx.translateBy(x: -470, y: -735)
        silentTrainClose(t, 0, ctx: ctx)
        ctx.restoreGState()
    case 1:
        let zoom = (again ? 4.6 : 3.0) + 0.5 * since
        silentWorld(.low(SilentStage.mouse + 75, zoom, rail: again ? 1000 : 700), ctx: ctx) {
            silentPut("mouse-rub-\(silentStep(t, 10))", x: SilentStage.mouse, ctx: ctx)
        }
        silentGlow(at: CGPoint(x: -150, y: 430), radius: 900, strength: 0.6, ctx: ctx)
    case 2:
        let zoom = (again ? 3.6 : 2.3) + 0.4 * since
        silentWorld(.low(330, zoom, rail: 405 + zoom * 225), ctx: ctx) {
            silentPut(again ? "benjie-hat-\(silentStep(t, 9))" : "benjie-polish-\(silentStep(t, 9))", x: 185, ctx: ctx)
        }
        silentGlow(at: CGPoint(x: -150, y: 430), radius: 1100, strength: 0.8, ctx: ctx)
    default:
        silentFace(t, light: again ? 1 : 0.75, zoom: again ? 4.2 : 2.9, blink: 99, ctx: ctx)
    }
}

/// The wide shot: the train is tiny, it bumps into her, and everyone has to live with that.
func silentReveal(_ t: Double, ctx: CGContext) {
    let c = SilentCue.self
    let s = SilentStage.self
    let bumped = t - c.bump
    let trainX =
        bumped < 0
        ? ramp(t, c.reveal, c.bump, s.train - 270, s.train, { $0 })
        : s.train - (bumped < 0.3 ? 16 * sin(.pi * bumped / 0.3) : 0)

    // Snap back from the lamp to the whole stage. Later, drift in on the 3 of them for the look.
    let out = easeOut(clamp01((t - c.reveal) / 0.17))
    let near = easeInOut(clamp01((t - 20.7) / 0.9))
    var camera = SilentCamera(
        x: lerp(trainX + 170, 540, out), y: lerp(s.ground - 70, 405, out), zoom: exp(lerp(log(6), 0, out)))
    if near > 0 {
        let zoom = 1 + 0.3 * near
        camera = .low(lerp(540, 470, near), zoom)
    }

    silentWorld(camera, ctx: ctx) {
        let blinks = [15.95, 21.72]
        let blinking = blinks.contains { t >= $0 && t < $0 + 0.14 }
        let her: String
        if blinking {
            her = t < 16.09 ? "calico-blink" : "calico-blink-back"
        } else if t < 16.09 {
            her = "calico-tied"
        } else if t < 16.45 || t >= c.look {
            her = "calico-side"
        } else {
            her = "calico-down"
        }
        // The bump moves her by one sprite pixel, briefly.
        silentPut(her, x: s.calico + (bumped >= 0 && bumped < 0.1 ? 9 : 0), ctx: ctx)

        // One frame of the key's turn for each click, counted so it runs down facing us, plainly a key.
        let turn = (4 - c.clicks.count { $0 > t } % 4) % 4
        let wheels = bumped < 0 ? silentStep(t, 12) : 0
        let hop = bumped < 0 ? Double(silentStep(t, 12)) * 3 : 0
        silentPut("toy-\(turn)-\(wheels)", x: trainX, up: hop, ctx: ctx)

        silentMouseExit(t, ctx: ctx)
        silentSave(t, ctx: ctx)
    }
    if t < c.reveal + 0.12 {
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.8 * (1 - (t - c.reveal) / 0.12)))
        ctx.fill(CGRect(origin: .zero, size: s.size))
    }
}

/// The mouse gloats until the bump, stares, edges back 2 steps, then runs off to the right holding his hat on.
func silentMouseExit(_ t: Double, ctx: CGContext) {
    let c = SilentCue.self
    let x = SilentStage.mouse
    let run = c.scurry + 0.65
    if t < c.bump {
        silentPut("mouse-rub-\(silentStep(t, 10))", x: x, ctx: ctx)
    } else if t < c.scurry {
        silentPut("mouse-stare", x: x, up: arc((t - c.bump) / 0.16, height: 14), ctx: ctx)
    } else if t < run {
        let steps = [c.scurry, c.scurry + 0.3].map { easeOut(clamp01((t - $0) / 0.12)) }
        silentPut(
            "mouse-stare", x: x + 30 * (steps[0] + steps[1]), up: 7 * sin(.pi * steps[0]) + 7 * sin(.pi * steps[1]),
            ctx: ctx)
    } else {
        let gone = t - run
        silentPut("mouse-flee-\(silentStep(gone, 18))", x: x + 60 + 420 * gone + 300 * gone * gone, ctx: ctx)
        silentPuffs(gone, x: x + 70, direction: -1, ctx: ctx)
    }
}

/// Benjie leaps in behind a train that stopped 4 seconds ago, and holds it back.
func silentSave(_ t: Double, ctx: CGContext) {
    let at = t - SilentCue.pose
    guard at >= 0 else { return }
    let x = SilentStage.benjie
    let land = 0.5
    if at < land {
        let u = at / land
        silentPut("benjie-leap", x: lerp(-420, x, u), up: 230 * sin(.pi * (0.25 + 0.75 * u)), ctx: ctx)
        return
    }
    silentPuffs(at - land, x: x + 60, direction: -1, ctx: ctx)
    if at < land + 0.12 {
        silentPut("benjie-bow-0", x: x, squash: 0.9, ctx: ctx)
    } else if at < 0.95 {
        silentPut("benjie", x: x, ctx: ctx)
    } else {
        // The paw goes down on the third chord, with a small swell of the chest.
        let swell = 1 + 0.05 * sin(.pi * clamp01((at - 0.95) / 0.25))
        silentPut("benjie-brace", x: x, squash: swell, ctx: ctx)
    }
    silentGlint(at - 1.5, at: CGPoint(x: x + 21 * 9, y: SilentStage.ground - 23.5 * 9), ctx: ctx)
}

/// The picture closes to a circle on Benjie's face, waits, and shuts.
func silentIris(_ t: Double, ctx: CGContext) {
    let at = t - SilentCue.theEnd
    guard at > 0 else { return }
    let radius = keyframes(at, [(0, 760), (0.7, 150), (1.0, 150), (1.2, 0)])
    // His face, through the camera the look leaves: 1.3 times life size, centred on 470.
    let face = CGPoint(x: 540 + (SilentStage.benjie + 150 - 470) * 1.3, y: 738 - 23 * 9 * 1.3)
    let middle = lerp(CGPoint(x: 540, y: 405), face, easeOut(clamp01(at / 0.6)))
    ctx.addRect(CGRect(origin: .zero, size: SilentStage.size))
    ctx.addEllipse(in: CGRect(x: middle.x - radius, y: middle.y - radius, width: 2 * radius, height: 2 * radius))
    ctx.setFillColor(CGColor(gray: 0, alpha: 1))
    ctx.fillPath(using: .evenOdd)
}

// MARK: - The film

/// A title card, in the strip's own context, with y going down. The user wants the cards plain: they never move.
func silentCard(_ lines: String..., size letters: Double = 104, alpha: Double = 1, ctx: CGContext) {
    let size = SilentStage.size
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.translateBy(x: 0, y: size.height)
    ctx.scaleBy(x: 1, y: -1)
    TitleCard.draw(lines, in: CGRect(origin: .zero, size: size), size: letters, ctx: ctx)
    ctx.restoreGState()
}

/// The opening again, backwards and at 4 times the speed, then a cut to the card.
func silentRewind(_ t: Double, ctx: CGContext) {
    let at = t - SilentCue.rewind
    if at < silentRewindLength {
        silentOpening(max(0, 1.98 - at * 4), ctx: ctx)
    } else {
        silentCard("Earlier *that day*", ctx: ctx)
    }
}
let silentRewindLength = 0.5

/// Whether a title card is up at `t`.
func silentCardUp(_ t: Double) -> Bool {
    let c = SilentCue.self
    return (c.rewind + silentRewindLength..<c.sneak).contains(t) || (c.heroCard..<c.hero).contains(t)
        || (c.credit..<c.theEnd).contains(t) || t >= c.theEnd + 1.25
}

/// The shot at `t`, in colour, on the strip.
func silentStrip(_ t: Double, ctx: CGContext) {
    let c = SilentCue.self
    switch t {
    case ..<c.rewind: silentOpening(t, ctx: ctx)
    case ..<c.sneak: silentRewind(t, ctx: ctx)
    case ..<c.heroCard: silentSneak(t, ctx: ctx)
    case ..<c.hero: silentCard("Our *hero* arrives", ctx: ctx)
    case ..<c.montage: silentHero(t, ctx: ctx)
    case ..<c.closeUp: silentMontage(t, ctx: ctx)
    case ..<c.reveal: silentTrainClose(t, 0.2 + 0.8 * (t - c.closeUp) / (c.reveal - c.closeUp), ctx: ctx)
    case ..<c.credit: silentReveal(t, ctx: ctx)
    case ..<c.theEnd:
        // The second line's place is kept from the start, so the first does not move.
        silentCard("The day is *saved*", t < c.accordingTo ? " " : "according to *Benjie*", size: 92, ctx: ctx)
    case ..<(c.theEnd + 1.25):
        silentReveal(t, ctx: ctx)
        silentIris(t, ctx: ctx)
    default: silentCard("The *End*", alpha: clamp01((t - c.theEnd - 1.25) / 0.2), ctx: ctx)
    }
}

/// Specks, a hair now and then and a pair of faint scratches, new for each of 24 frames a second.
func silentDirt(_ t: Double, ctx: CGContext) {
    let frame = Int(t * 24)
    let size = SilentStage.size
    func random(_ n: Int) -> Double { hash(frame * 31 + n) }
    for i in 0..<9 {
        let dark = i % 3 != 0
        ctx.setFillColor(CGColor(gray: dark ? 0.05 : 1, alpha: 0.8))
        let d = 2 + 2.5 * random(i + 100)
        ctx.fillEllipse(in: CGRect(x: random(i) * size.width, y: random(i + 50) * size.height, width: d, height: d))
    }
    // Each scratch wanders, and is there about half the time.
    for i in 0..<2 where hash(Int(t * 1.5) + i * 77) > 0.5 {
        let x = (hash(Int(t * 1.5) + i * 13) * 0.9 + 0.05) * size.width + 3 * random(i + 200)
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.2))
        ctx.fill(CGRect(x: x, y: 0, width: 1.5, height: size.height))
    }
    // The hair stays for 2 frames.
    let hair = frame / 2
    if hash(hair * 7) > 0.86 {
        let start = CGPoint(x: hash(hair + 1) * 900 + 60, y: hash(hair + 2) * 600 + 60)
        ctx.setStrokeColor(CGColor(gray: 0.05, alpha: 0.75))
        ctx.setLineWidth(2)
        ctx.move(to: start)
        ctx.addCurve(
            to: CGPoint(x: start.x + 30, y: start.y + 75), control1: CGPoint(x: start.x + 25, y: start.y + 10),
            control2: CGPoint(x: start.x + 75, y: start.y + 50))
        ctx.strokePath()
    }
}

/// Turns the strip sepia in place, with grain, a flicker and darker corners.
func silentSepia(_ strip: CGContext, t: Double) {
    let w = strip.width
    let h = strip.height
    let pixels = strip.data!.bindMemory(to: UInt8.self, capacity: strip.bytesPerRow * h)
    // The tint of each brightness: near black, then brown, then cream.
    let stops: [(Double, [Double])] = [
        (0, [16, 8, 4]), (0.25, [66, 36, 16]), (0.55, [168, 114, 64]), (0.8, [232, 194, 142]), (1, [255, 246, 226]),
    ]
    var tint = [UInt8](repeating: 0, count: 256 * 3)
    for level in 0..<256 {
        let u = Double(level) / 255
        let i = min(stops.count - 2, stops.lastIndex { $0.0 <= u } ?? 0)
        let v = (u - stops[i].0) / (stops[i + 1].0 - stops[i].0)
        for c in 0..<3 { tint[level * 3 + c] = UInt8(lerp(stops[i].1[c], stops[i + 1].1[c], v)) }
    }
    let frame = Int(t * 24)
    let flicker = Float(1 + 0.05 * (hash(frame + 900) - 0.5))
    var state = UInt32(truncatingIfNeeded: frame &* 2_654_435_761) | 1
    for y in 0..<h {
        let fy = (Float(y) / Float(h) - 0.5) * 2
        let row = y * strip.bytesPerRow
        for x in 0..<w {
            let fx = (Float(x) / Float(w) - 0.5) * 2
            let i = row + x * 4
            state ^= state << 13
            state ^= state >> 17
            state ^= state << 5
            let grain = Float(state & 0xff) / 255 * 20 - 10
            let light = 0.36 * Float(pixels[i]) + 0.52 * Float(pixels[i + 1]) + 0.12 * Float(pixels[i + 2])
            let corner = 1 - 0.13 * (fx * fx + fy * fy)
            let level = Int(max(0, min(255, light * flicker * corner + grain))) * 3
            pixels[i] = tint[level]
            pixels[i + 1] = tint[level + 1]
            pixels[i + 2] = tint[level + 2]
        }
    }
}

let silentStripContext = CGContext(
    data: nil, width: Int(SilentStage.size.width), height: Int(SilentStage.size.height), bitsPerComponent: 8,
    bytesPerRow: Int(SilentStage.size.width) * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

func silentScene(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catHidden = true
    shot.draw(.screen) { ctx in
        let size = SilentStage.size
        let strip = silentStripContext
        strip.saveGState()
        strip.setFillColor(CGColor(gray: 0, alpha: 1))
        strip.fill(CGRect(origin: .zero, size: size))
        strip.translateBy(x: 0, y: size.height)
        strip.scaleBy(x: 1, y: -1)
        strip.saveGState()
        // The film weaves a pixel or so in the gate, but not under a card.
        if !silentCardUp(t) {
            strip.translateBy(x: 1.6 * sin(t * 5.3), y: 1.4 * (hash(Int(t * 24) + 300) - 0.5))
        }
        silentStrip(t, ctx: strip)
        strip.restoreGState()
        silentDirt(t, ctx: strip)
        strip.restoreGState()
        silentSepia(strip, t: t)
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        drawImage(
            strip.makeImage()!, in: CGRect(x: 0, y: SilentStage.top, width: size.width, height: size.height), ctx: ctx)
    }
    return shot
}

#endif
