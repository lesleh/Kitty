import SwiftUI

/// Draws a pose with a pet's art onto a grid of square sprite pixels.
enum PoseRenderer {
    /// `top` is the grid row of the frame's top edge. `lift` raises the pet by that many pixels for a hop,
    /// leaving its ground shadow and any effects where they are.
    static func draw(_ pose: Pose, art: PetArt, top: Int, lift: Int, scale: CGFloat, in context: GraphicsContext) {
        let frames = art.frames(pose.animation)
        let frame = frames[pose.frame % frames.count]
        let lift = max(lift, pose.lift)
        let y = top - lift
        let x = pose.offsetX
        if let shadow = frame.shadow {
            let ground = top + frame.height - 1
            drawShadow(shadow, under: frame, x: x, ground: ground, flipped: pose.isFlipped, scale: scale, in: context)
        }
        context.draw(frame, x: x, y: y, scale: scale, flipped: pose.isFlipped)

        let face = art.face
        if let eyes = pose.eyes {
            for eye in face.eyes {
                drawEye(eyes, face: face, x: x + eye.x, y: y + eye.y, scale: scale, in: context)
            }
        }
        let mouth: Sprite? =
            switch pose.mouth {
            case .closed: nil
            case .open: face.mouthOpen
            case .tongue: face.tongue
            case .yawn: face.mouthYawn
            }
        if let mouth {
            context.draw(mouth, x: x + face.mouth.x, y: y + face.mouth.y, scale: scale)
        }
        let effects = art.effects
        for effect in pose.effects {
            switch effect {
            case .heart:
                let x = (frames[0].width - effects.heart.width + 1) / 2
                context.draw(effects.heart, x: x, y: effects.heartTop, scale: scale)
            case .purr:
                context.draw(effects.purr, x: effects.purrAt.x, y: effects.purrAt.y, scale: scale)
            case .sleepZs(let rise):
                context.draw(effects.smallZ, x: effects.smallZAt.x, y: effects.smallZAt.y - rise, scale: scale)
                context.draw(effects.bigZ, x: effects.bigZAt.x, y: effects.bigZAt.y - rise, scale: scale)
            }
        }
    }

    /// The pet sitting and looking straight ahead, for previews such as the Settings window.
    static func drawPortrait(of art: PetArt, scale: CGFloat, in context: GraphicsContext) {
        draw(Pose(animation: .sit, eyes: .open(Gaze())), art: art, top: 0, lift: 0, scale: scale, in: context)
    }

    private static func drawEye(
        _ eyes: Pose.Eyes, face: PetArt.Face, x: Int, y: Int, scale: CGFloat, in context: GraphicsContext
    ) {
        switch eyes {
        case .happy: context.draw(face.eyeHappy, x: x, y: y, scale: scale)
        case .hunting: context.draw(face.eyeHunting, x: x, y: y, scale: scale)
        case .closed: context.draw(face.eyeClosed, x: x, y: y, scale: scale)
        case .open(let gaze):
            let looking = Gaze(x: gaze.x.clamped(to: -1...1), y: gaze.y.clamped(to: -1...1))
            if let eye = face.eyesOpen[looking] ?? face.eyesOpen[Gaze()] {
                context.draw(eye, x: x, y: y, scale: scale)
            }
        }
    }

    /// A soft shadow on the ground row, left where it is when the pet hops.
    private static func drawShadow(
        _ shadow: Range<Int>, under frame: Sprite, x: Int, ground: Int, flipped: Bool, scale: CGFloat,
        in context: GraphicsContext
    ) {
        let left = flipped ? frame.width - shadow.upperBound : shadow.lowerBound
        let rect = CGRect(
            x: CGFloat(x + left) * scale, y: CGFloat(ground) * scale, width: CGFloat(shadow.count) * scale,
            height: scale)
        context.fill(Path(rect), with: .color(groundShadow))
    }

    private static let groundShadow = Color.black.opacity(0.22)
}
