// Rain over the whole frame, for any video: on the glass of a window, or falling past the lens.

import CoreGraphics
import Foundation

struct Rain: Layer {
    enum Style {
        /// Streaks and slow beads running down a window, over the graded frame.
        case glass
        /// Rain in the scene, where the near drops are faster, longer and brighter.
        case lens
    }

    let style: Style
    /// How hard it rains, from 0 to 1.
    var amount = 1.0
    /// The rain's own time, which can stop still for a hush. Pass the video's time for steady rain.
    let time: Double
    /// The length of the loop, in seconds. Every drop falls a whole number of times in it, so the last frame runs into
    /// the first.
    var loop = duration
    var depth: Depth { .screen }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        guard amount > 0 else { return }
        ctx.saveGState()
        ctx.setLineCap(.round)
        switch style {
        case .glass:
            drawStreaks(ctx: ctx)
            drawBeads(ctx: ctx)
        case .lens: drawPast(ctx: ctx)
        }
        ctx.restoreGState()
    }

    /// How far down a drop is that falls `span` about `falls` times a second, from `start` of the way down.
    private func fallen(_ span: Double, falls: Double, start: Double) -> Double {
        let speed = span * max(1, (falls * loop).rounded()) / loop
        return (start * span + time * speed).truncatingRemainder(dividingBy: span)
    }

    private func drawStreaks(ctx: CGContext) {
        for i in 0..<120 {
            let length = 50 + 110 * hash(i * 3 + 1)
            let y = fallen(2400, falls: Double(20 + i % 7) / 20, start: hash(i * 3 + 2)) - 240
            let x = hash(i * 3) * 1300 - 110 + 0.2 * y
            ctx.setStrokeColor(CGColor(srgbRed: 0.86, green: 0.9, blue: 1, alpha: (0.1 + 0.16 * hash(i * 5)) * amount))
            ctx.setLineWidth(1.5 + 2 * hash(i * 7))
            ctx.move(to: CGPoint(x: x, y: y))
            ctx.addLine(to: CGPoint(x: x + 0.2 * length, y: y + length))
            ctx.strokePath()
        }
    }

    /// Beads sliding down the glass, each with a faint trail.
    private func drawBeads(ctx: CGContext) {
        for i in 0..<16 {
            let r = 5 + 7 * hash(i * 11 + 3)
            let y = fallen(2100, falls: Double(1 + i % 3) / 20, start: hash(i * 11 + 1)) - 90
            let x = 40 + 1000 * hash(i * 11 + 2)
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.07 * amount))
            ctx.fill(CGRect(x: x - r * 0.35, y: y - 140, width: r * 0.7, height: 140))
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.22 * amount))
            ctx.fillEllipse(in: CGRect(x: x - r, y: y - r * 1.2, width: r * 2, height: r * 2.4))
            ctx.setFillColor(CGColor(srgbRed: 0.1, green: 0.14, blue: 0.24, alpha: 0.25 * amount))
            ctx.fillEllipse(in: CGRect(x: x - r * 0.5, y: y, width: r, height: r * 0.9))
        }
    }

    private func drawPast(ctx: CGContext) {
        for i in 0..<160 {
            let near = hash(i * 3 + 9)
            let length = 40 + 120 * near
            let y = fallen(2200, falls: (1500 + 1700 * near) / 2200, start: hash(i * 3 + 2)) - 140
            let x = hash(i * 3) * 1240 - 80 + 0.12 * y
            ctx.setStrokeColor(CGColor(srgbRed: 0.72, green: 0.8, blue: 1, alpha: (0.06 + 0.16 * near) * amount))
            ctx.setLineWidth(1 + 2.5 * near)
            ctx.move(to: CGPoint(x: x, y: y))
            ctx.addLine(to: CGPoint(x: x + 0.12 * length, y: y + length))
            ctx.strokePath()
        }
    }
}
