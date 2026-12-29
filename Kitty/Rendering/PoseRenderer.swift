import CoreGraphics

/// Draws a pose with a pet's art into a bitmap, one pixel to each sprite pixel.
enum PoseRenderer {
    /// `top` is the bitmap row of the frame's top edge, below 0 to leave out the frame's top rows. `lift` raises the pet by that many pixels for a hop,
    /// leaving its ground shadow and any effects where they are.
    static func image(of pose: Pose, art: PetArt, top: Int, lift: Int) -> CGImage {
        let size = art.frameSize
        let bitmap = SpriteBitmap(width: size.width, height: top + size.height)
        let frames = art.frames(pose.animation)
        let frame = frames[pose.frame % frames.count]
        let lift = max(lift, pose.lift)
        let y = top - lift
        let x = pose.offsetX
        if let shadow = frame.shadow {
            let ground = top + frame.height - 1
            drawShadow(shadow, under: frame, x: x, ground: ground, flipped: pose.isFlipped, in: bitmap)
        }
        bitmap.draw(frame, x: x, y: y, flipped: pose.isFlipped)

        let face = art.face
        if let eyes = pose.eyes, !art.ownEyes.contains(pose.animation) {
            for eye in face.eyesAt {
                drawEyes(eyes, face: face, x: x + eye.x, y: y + eye.y, in: bitmap)
            }
        }
        if let mouth = pose.mouth.flatMap({ face.mouths[$0] }) {
            bitmap.draw(mouth, x: x + face.mouthAt.x, y: y + face.mouthAt.y)
        }
        for effect in pose.effects {
            for placed in art.effects[effect] ?? [] {
                bitmap.draw(placed.sprite, x: placed.at.x, y: placed.at.y - pose.effectsRise)
            }
        }
        return bitmap.makeImage()
    }

    /// The pet sitting and looking straight ahead, for previews such as the Settings window.
    static func portrait(of art: PetArt) -> CGImage {
        image(of: Pose(animation: .sit, eyes: .open(Gaze())), art: art, top: -art.headroom, lift: 0)
    }

    private static func drawEyes(_ eyes: Pose.Eyes, face: PetArt.Face, x: Int, y: Int, in bitmap: SpriteBitmap) {
        let sprite =
            switch eyes {
            case .named(let name): face.eyes[name]
            case .open(let gaze):
                face.eyesOpen[Gaze(x: gaze.x.clamped(to: -1...1), y: gaze.y.clamped(to: -1...1))]
            }
        if let sprite {
            bitmap.draw(sprite, x: x, y: y)
        }
    }

    /// A soft shadow on the ground row, left where it is when the pet hops.
    private static func drawShadow(
        _ shadow: Range<Int>, under frame: Sprite, x: Int, ground: Int, flipped: Bool, in bitmap: SpriteBitmap
    ) {
        let left = flipped ? frame.width - shadow.upperBound : shadow.lowerBound
        bitmap.fill(x: x + left, y: ground, width: shadow.count, height: 1, with: groundShadow)
    }

    static let groundShadow = CGColor(gray: 0, alpha: 0.22)
}
