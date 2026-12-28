// The layers any video can add to a shot: pops, click ripples, speed lines, dust and confetti, and the cursor.

import AppKit
import CoreGraphics
import CoreText
import Foundation

/// Text that pops off a hit, as arcade games show a combo: it springs in, rises and fades.
struct Pop: Layer {
    let text: String
    let at: CGPoint
    let age: Double
    var size = 20.0
    var colour = accent
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawPop(self, ctx: ctx) }
}

/// A ripple spreading from a click.
struct Ripple: Layer {
    let at: CGPoint
    let age: Double
    var depth: Depth { .clicks }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawRipple(at: at, age: age, ctx: ctx) }
}

/// Chunky pixel streaks trailing the running main cat.
struct SpeedLines: Layer {
    var depth: Depth { .desktop }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawSpeedLines(catX: shot.catX, t: t, ctx: ctx) }
}

/// A puff of pixel dust that flies up and out, then falls and fades.
struct Dust: Layer {
    let at: CGPoint
    let age: Double
    let seed: Int
    var depth: Depth { .desktop }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawDust(self, ctx: ctx) }
}

/// Pixel confetti that bursts up and out, then falls and fades.
struct Confetti: Layer {
    let at: CGPoint
    let age: Double
    let seed: Int
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawConfetti(self, ctx: ctx) }
}

func clicks(_ times: [Double], at point: CGPoint, _ t: Double, into shot: inout Shot) {
    for click in times where t >= click {
        let age = t - click
        if age < 0.1 { shot.cursorPress = 1 - age / 0.1 }
        if age < 0.4 { shot.add(Ripple(at: point, age: age)) }
    }
}

func drawPop(_ pop: Pop, ctx: CGContext) {
    guard pop.age < 0.8 else { return }
    let font = NSFont.systemFont(ofSize: pop.size, weight: .black)
    let attributed = NSAttributedString(
        string: pop.text,
        attributes: [
            .font: font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): pop.colour,
            NSAttributedString.Key(kCTStrokeColorAttributeName as String): CGColor(gray: 1, alpha: 1),
            NSAttributedString.Key(kCTStrokeWidthAttributeName as String): -7,
        ])
    let line = CTLineCreateWithAttributedString(attributed)
    let width = CTLineGetTypographicBounds(line, nil, nil, nil)
    let scale = pop.age < 0.15 ? lerp(0.4, 1, easeOutBack(pop.age / 0.15)) : 1
    let rise = 34 * easeOut(clamp01(pop.age / 0.8))
    ctx.saveGState()
    ctx.setAlpha(clamp01((0.8 - pop.age) / 0.25))
    ctx.translateBy(x: pop.at.x + 10, y: pop.at.y - 34 - rise)
    ctx.scaleBy(x: scale, y: -scale)
    ctx.textPosition = CGPoint(x: -width / 2, y: 0)
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

/// The macOS arrow pointer, tip at `point`, in screen points. `scale` makes it bigger, about its tip.
func drawCursor(at point: CGPoint, press: Double, scale: Double = 1, ctx: CGContext) {
    let outline: [(Double, Double)] = [(0, 0), (0, 17), (4, 13.2), (6.6, 19.3), (9.2, 18.2), (6.6, 12.2), (12, 12.2)]
    let arrow = CGMutablePath()
    arrow.addLines(between: outline.map { CGPoint(x: $0.0, y: $0.1) })
    arrow.closeSubpath()
    ctx.saveGState()
    ctx.translateBy(x: point.x, y: point.y)
    let squeeze = scale * (1 - 0.15 * press)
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

/// A scissors cursor in the arrow's style: 2 plain blades to the left and 2 rings to the right. `point` is the pivot,
/// each blade is `angle` degrees from the middle, and `reach` is the blades' length in points.
func drawScissors(at point: CGPoint, angle: Double, reach: Double = 27.4, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: point.x, y: point.y)
    // The shape is drawn with blades 13.7 long.
    ctx.scaleBy(x: reach / 13.7, y: reach / 13.7)
    ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: CGColor(gray: 0, alpha: 0.45))
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    ctx.setLineJoin(.round)
    for (edge, colour) in [(1.1, CGColor(gray: 1, alpha: 1)), (0, CGColor(gray: 0, alpha: 1))] {
        ctx.setFillColor(colour)
        ctx.setStrokeColor(colour)
        for side in [1.0, -1] {
            ctx.saveGState()
            ctx.rotate(by: -side * angle * .pi / 180)
            ctx.addLines(between: [CGPoint(x: 2, y: 1.2), CGPoint(x: 2, y: -1.2), CGPoint(x: -13.7, y: 0)])
            ctx.closePath()
            ctx.setLineWidth(2 * edge + 0.5)
            ctx.drawPath(using: .fillStroke)
            ctx.restoreGState()
            ctx.saveGState()
            // The rings never fully close, or they would merge.
            ctx.rotate(by: -side * max(angle, 21) * .pi / 180)
            ctx.setLineWidth(2 * edge + 2.3)
            ctx.move(to: .zero)
            ctx.addLine(to: CGPoint(x: 7.5, y: 0))
            ctx.strokePath()
            ctx.strokeEllipse(in: CGRect(x: 7.6, y: -3.4, width: 6.8, height: 6.8))
            ctx.restoreGState()
        }
    }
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

let confettiColours = [
    accent, CGColor(srgbRed: 0.93, green: 0.75, blue: 0.67, alpha: 1),
    CGColor(srgbRed: 0.5, green: 0.84, blue: 0.75, alpha: 1),
    CGColor(gray: 1, alpha: 1), CGColor(srgbRed: 0.97, green: 0.63, blue: 0.69, alpha: 1),
]

func drawConfetti(_ burst: Confetti, ctx: CGContext) {
    guard burst.age < 1.4 else { return }
    let fade = clamp01((1.4 - burst.age) / 0.4)
    for i in 0..<36 {
        let angle = -Double.pi * (0.1 + 0.8 * hash(burst.seed * 41 + i))
        let speed = 160 + 260 * hash(burst.seed * 23 + i)
        let x = burst.at.x + cos(angle) * speed * burst.age
        let y = burst.at.y + sin(angle) * speed * burst.age + 380 * burst.age * burst.age
        ctx.setFillColor(confettiColours[i % confettiColours.count].copy(alpha: fade)!)
        ctx.fill(CGRect(x: x, y: min(y, ground - 4), width: spritePixel, height: spritePixel))
    }
}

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

func drawDust(_ burst: Dust, ctx: CGContext) {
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

// MARK: - Glints, glows and puffs

/// A 4-pointed glint, as on polished brass, that swells and goes in 0.45 seconds. `pixel` is the size of its squares.
struct Glint: Layer {
    let at: CGPoint
    let age: Double
    var pixel = spritePixel
    var depth = Depth.front

    func draw(in shot: Shot, t: Double, ctx: CGContext) { draw(ctx: ctx) }
    func draw(ctx: CGContext) {
        guard age >= 0, age < 0.45 else { return }
        let arm = sin(.pi * age / 0.45) * 5 * pixel
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.fill(CGRect(x: at.x - arm, y: at.y - pixel / 2, width: arm * 2, height: pixel))
        ctx.fill(CGRect(x: at.x - pixel / 2, y: at.y - arm, width: pixel, height: arm * 2))
        ctx.fill(CGRect(x: at.x - pixel, y: at.y - pixel, width: 2 * pixel, height: 2 * pixel))
    }
}

/// A soft white light that whites out what is near it, such as a lamp coming closer.
struct Glow: Layer {
    let at: CGPoint
    let radius: Double
    /// From 0, for none, to 1, where the middle is pure white.
    let strength: Double
    var depth = Depth.front

    func draw(in shot: Shot, t: Double, ctx: CGContext) { draw(ctx: ctx) }
    func draw(ctx: CGContext) {
        guard strength > 0 else { return }
        let glow = CGGradient(
            colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
            colors: [
                CGColor(gray: 1, alpha: min(1, strength)), CGColor(gray: 1, alpha: min(1, strength) * 0.4),
                CGColor(gray: 1, alpha: 0),
            ] as CFArray, locations: [0, 0.35, 1])!
        ctx.saveGState()
        ctx.setBlendMode(.screen)
        ctx.drawRadialGradient(glow, startCenter: at, startRadius: 0, endCenter: at, endRadius: radius, options: [])
        ctx.restoreGState()
    }
}

/// Soft square puffs that drift up and away from a landing or a quick exit in half a second. `at` is on the ground,
/// and `direction` is 1 for right and -1 for left.
struct Puffs: Layer {
    let at: CGPoint
    let age: Double
    let direction: Double
    var pixel = spritePixel
    var depth = Depth.front

    func draw(in shot: Shot, t: Double, ctx: CGContext) { draw(ctx: ctx) }
    func draw(ctx: CGContext) {
        guard age >= 0, age < 0.5 else { return }
        ctx.setFillColor(CGColor(gray: 0.95, alpha: 0.8 * (1 - age / 0.5)))
        for i in 0..<4 {
            let far = easeOut(age / 0.5) * (4 + 3 * hash(i + 3)) * pixel
            let size = pixel * (i % 2 == 0 ? 2 : 1)
            let y = at.y - Double(i) * pixel * 0.8 - far * 0.35 - size
            ctx.fill(CGRect(x: at.x + direction * far, y: y, width: size, height: size))
        }
    }
}
