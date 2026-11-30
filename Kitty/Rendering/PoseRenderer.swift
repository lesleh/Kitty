import SwiftUI

/// Draws a pose with a pet's art onto a grid of square sprite pixels.
enum PoseRenderer {
    /// `top` is the grid row of the frame's top edge. `lift` raises the pet by that many pixels for a hop,
    /// leaving its ground shadow and any effects where they are.
    static func draw(_ pose: Pose, art: PetArt, top: Int, lift: Int, scale: CGFloat, in context: GraphicsContext) {
        let frames = frames(for: pose.animation, in: art)
        let y = top - lift
        context.draw(
            frames[pose.frame % frames.count], x: 0, y: y, scale: scale, flipped: pose.isFlipped, groundOffset: lift)

        if let eyes = pose.eyes {
            for eye in CatArt.eyes {
                drawEye(eyes, x: eye.x, y: y + eye.y, scale: scale, in: context)
            }
        }
        if pose.isMouthOpen {
            context.draw(CatArt.mouthOpen, x: CatArt.mouth.x, y: y + CatArt.mouth.y, scale: scale)
        }
        for effect in pose.effects {
            switch effect {
            case .heart:
                let width = frames[0].width
                context.draw(CatArt.heart, x: (width - CatArt.heart.width + 1) / 2, y: 2, scale: scale)
            case .sleepZs(let rise):
                context.draw(CatArt.smallZ, x: 15, y: 15 - rise, scale: scale)
                context.draw(CatArt.bigZ, x: 20, y: 7 - rise, scale: scale)
            }
        }
    }

    /// The pet sitting and looking straight ahead, for previews such as the Settings window.
    static func drawPortrait(of art: PetArt, scale: CGFloat, in context: GraphicsContext) {
        draw(Pose(animation: .sit, eyes: .open(Gaze())), art: art, top: 0, lift: 0, scale: scale, in: context)
    }

    private static func frames(for animation: AnimationName, in art: PetArt) -> [Sprite] {
        switch animation {
        case .walk: art.walking
        case .sleep: art.sleeping
        case .swatLeft: art.swatLeft
        case .swatRight: art.swatRight
        default: art.sitting
        }
    }

    private static func drawEye(_ eyes: Pose.Eyes, x: Int, y: Int, scale: CGFloat, in context: GraphicsContext) {
        switch eyes {
        case .happy: context.draw(CatArt.eyeHappy, x: x, y: y, scale: scale)
        case .hunting: context.draw(CatArt.eyeHunting, x: x, y: y, scale: scale)
        case .closed: context.draw(CatArt.eyeClosed, x: x, y: y, scale: scale)
        case .open(let gaze):
            context.draw(CatArt.eyeOpen, x: x, y: y, scale: scale)
            drawPupil(gaze, eyeX: x, eyeY: y, scale: scale, in: context)
        }
    }

    /// The slit pupil, moved one pixel towards what the pet is looking at and kept inside the iris.
    private static func drawPupil(_ gaze: Gaze, eyeX: Int, eyeY: Int, scale: CGFloat, in context: GraphicsContext) {
        guard let colour = Palette.colours["k"] else { return }
        let pupil = CatArt.pupil
        for y in (pupil.y + gaze.y)..<(pupil.y + gaze.y + pupil.height) {
            for x in (pupil.x + gaze.x)..<(pupil.x + gaze.x + pupil.width)
            where ["G", "g"].contains(CatArt.eyeOpen.pixel(x: x, y: y)) {
                let rect = CGRect(
                    x: CGFloat(eyeX + x) * scale, y: CGFloat(eyeY + y) * scale, width: scale, height: scale)
                context.fill(Path(rect), with: .color(colour))
            }
        }
    }
}
