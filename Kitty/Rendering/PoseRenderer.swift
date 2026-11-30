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
            for eye in face.eyesAt {
                drawEyes(eyes, face: face, x: x + eye.x, y: y + eye.y, scale: scale, in: context)
            }
        }
        if let mouth = pose.mouth.flatMap({ face.mouths[$0] }) {
            context.draw(mouth, x: x + face.mouthAt.x, y: y + face.mouthAt.y, scale: scale)
        }
        for effect in pose.effects {
            for placed in art.effects[effect] ?? [] {
                context.draw(placed.sprite, x: placed.at.x, y: placed.at.y - pose.effectsRise, scale: scale)
            }
        }
    }

    /// The pet sitting and looking straight ahead, for previews such as the Settings window.
    static func drawPortrait(of art: PetArt, scale: CGFloat, in context: GraphicsContext) {
        draw(Pose(animation: .sit, eyes: .open(Gaze())), art: art, top: 0, lift: 0, scale: scale, in: context)
    }

    private static func drawEyes(
        _ eyes: Pose.Eyes, face: PetArt.Face, x: Int, y: Int, scale: CGFloat, in context: GraphicsContext
    ) {
        let sprite =
            switch eyes {
            case .named(let name): face.eyes[name]
            case .open(let gaze):
                face.eyesOpen[Gaze(x: gaze.x.clamped(to: -1...1), y: gaze.y.clamped(to: -1...1))]
            }
        if let sprite {
            context.draw(sprite, x: x, y: y, scale: scale)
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
