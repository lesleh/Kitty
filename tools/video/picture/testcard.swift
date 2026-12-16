// A test card for calibrating the TypeScript composer: one second that uses every way the picture draws, with
// positions that creep by a fraction of a pixel and a zoom that sweeps from wide to close.
// tools/composer/src/videos/testcard.ts draws the same.
// Built only with -D REFERENCE, by tools/composer/reference.sh.

#if PICTURE && REFERENCE

import CoreGraphics
import Foundation

struct TestCardVideo: Video {
    let name = "testcard"
    var length: Double { 1 }
    func scene(_ t: Double) -> Shot { testCardScene(t) }
    var captions: [(Double, String)] {
        [(0, "I made *4 cats*\nfor my Mac"), (0.5, "tell me your\n*cat's colour*\n~I'll draw it next")]
    }
}

/// Flat colour swatches, in video pixels: each colour the picture uses, over black and over white.
let testCardSwatches: [CGColor] = [
    accent, ink, CGColor(gray: 0.28, alpha: 1), CGColor(gray: 0, alpha: 0.22), CGColor(gray: 1, alpha: 0.75),
    CGColor(gray: 0, alpha: 0.5), CGColor(srgbRed: 1, green: 0.97, blue: 0.9, alpha: 0.85),
    CGColor(srgbRed: 0.1, green: 0.1, blue: 0.16, alpha: 1),
    CGColor(srgbRed: 0.03, green: 0.05, blue: 0.2, alpha: 0.42),
]

func testCardScene(_ t: Double) -> Shot {
    let n = Int((t * 30).rounded())
    let creep = Double(n) * 0.137
    var shot = Shot()
    // The zoom sweeps the range the videos use, from the wide row shots to the close-ups.
    shot.camera = Camera(x: home + faceOffset.x + creep, zoom: 1.1 + Double(n) * 0.065, feet: 1450, below: 100)
    shot.catX = home + creep
    switch n {
    case ..<10:
        shot.pose = Pose(eyes: .gaze(n % 3 - 1, 1), mouth: "open", effects: ["heart"], lift: Double(n % 3))
        shot.effectScale = 0.6 + Double(n) * 0.04
    case ..<20:
        shot.mystery = true
        shot.pose = Pose(eyes: .named("hunting"))
    default:
        shot.pose = Pose(
            animation: "sleep", frame: n % 2, flipped: true, effects: ["sleep", "purr"], effectsRise: n % 2)
    }
    shot.add(RowCat(coat: .calico, x: 60 + creep, pose: Pose(animation: "walk", frame: n % 4, flipped: n % 2 == 1)))
    shot.add(SpeedLines())
    shot.add(Dust(at: CGPoint(x: 200 + creep, y: ground), age: Double(n % 15) / 30, seed: 3))
    shot.add(Confetti(at: CGPoint(x: 300 + creep, y: ground - 40), age: Double(n) / 30, seed: 4))
    shot.add(Ripple(at: CGPoint(x: 330 + creep, y: 650), age: Double(n % 12) / 30))
    shot.add(Pop(text: "+1 PAT", at: CGPoint(x: 260 + creep, y: 640), age: Double(n % 24) / 30))
    shot.cursor = CGPoint(x: 330 + creep, y: 650 + creep)
    shot.cursorPress = Double(n % 5) / 4
    shot.night = n % 6 == 5 ? 0.3 : 0
    shot.flash = n % 7 == 6 ? 0.2 : 0
    shot.draw(.screen) { ctx in
        for (i, colour) in testCardSwatches.enumerated() {
            let x = 40 + Double(i) * 110
            ctx.setFillColor(CGColor(gray: 0, alpha: 1))
            ctx.fill(CGRect(x: x, y: 1650, width: 100, height: 50))
            ctx.setFillColor(CGColor(gray: 1, alpha: 1))
            ctx.fill(CGRect(x: x, y: 1700, width: 100, height: 50))
            ctx.setFillColor(colour)
            ctx.fill(CGRect(x: x, y: 1650, width: 100, height: 100))
        }
    }
    return shot
}

#endif
