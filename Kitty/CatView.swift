import AppKit
import SwiftUI

/// Draws the cat on a grid of square pixels and handles clicks and drags.
struct CatView: View {
    /// Size of one sprite pixel, in points.
    nonisolated static let pixel: CGFloat = 4
    /// Rows above the cat, for the heart and the Zs.
    static let effectsRows = 10
    static let gridWidth = CatArt.sitting.width
    static let gridHeight = effectsRows + CatArt.sitting.height
    static let windowSize = CGSize(width: CGFloat(gridWidth) * pixel, height: CGFloat(gridHeight) * pixel)
    /// Distance from the bottom of the window to the middle of the eyes.
    static let faceCentreFromBottom =
        CGFloat(gridHeight - effectsRows - CatArt.eyes[0].y - CatArt.eyeOpen.height / 2) * pixel

    let model: PetModel
    let onDragBegan: (CGSize) -> Void
    let onDragChanged: () -> Void

    @State private var isDragging = false

    /// Everything the drawing needs, copied out of the model.
    private struct Pose {
        var mood: PetModel.Mood
        var activity: PetModel.Activity
        var isFacingLeft: Bool
        var gaze: PetModel.Gaze
        var isBlinking: Bool
        var stepFrame: Int
        var tailFrame: Int
        var breathFrame: Int
    }

    var body: some View {
        // Read the model here, outside the Canvas, so SwiftUI redraws when it changes.
        let pose = Pose(
            mood: model.mood,
            activity: model.activity,
            isFacingLeft: model.isFacingLeft,
            gaze: model.gaze,
            isBlinking: model.isBlinking,
            stepFrame: model.stepFrame,
            tailFrame: model.tailFrame,
            breathFrame: model.breathFrame
        )

        // The hop is passed into the drawing so only the cat moves: the heart and the
        // ground shadow stay put, and nothing is pushed out of the top of the window.
        KeyframeAnimator(initialValue: 0.0, trigger: model.petCount) { hop in
            // Snap to whole sprite pixels so the hop stays crisp.
            let lift = max(0, Int(hop.rounded()))
            Canvas { context, _ in
                Self.paint(pose, lift: lift, in: context)
            }
        } keyframes: { _ in
            CubicKeyframe(4, duration: 0.12)
            SpringKeyframe(0, duration: 0.4, spring: .bouncy)
        }
        .frame(width: Self.windowSize.width, height: Self.windowSize.height)
        .contentShape(CatHitArea())
        .onTapGesture { model.pet() }
        .gesture(drag)
        .contextMenu {
            Button("Quit Kitty") { NSApp.terminate(nil) }
        }
    }

    /// `lift` raises the sitting cat by that many sprite pixels, for the hop.
    private static func paint(_ pose: Pose, lift: Int, in context: GraphicsContext) {
        let top = effectsRows - lift

        if pose.mood == .asleep {
            let breath = pose.breathFrame
            context.draw(CatArt.sleeping[breath], x: 0, y: top, scale: pixel)
            // The Zs drift up a pixel on each breath.
            context.draw(CatArt.smallZ, x: 15, y: 13 - breath, scale: pixel)
            context.draw(CatArt.bigZ, x: 20, y: 5 - breath, scale: pixel)
            return
        }

        if case .walking = pose.activity {
            let frame = CatArt.walking[pose.stepFrame % CatArt.walking.count]
            context.draw(frame, x: 0, y: top, scale: pixel, flipped: pose.isFacingLeft)
            return
        }

        context.draw(CatArt.sitting, x: 0, y: top, scale: pixel, groundOffset: lift)
        let tail = CatArt.tails[pose.tailFrame]
        context.draw(tail.sprite, x: tail.x, y: top + tail.y, scale: pixel)

        for eye in CatArt.eyes {
            let x = eye.x
            let y = top + eye.y
            if pose.mood == .happy {
                context.draw(CatArt.eyeHappy, x: x, y: y, scale: pixel)
            } else if pose.isBlinking {
                context.draw(CatArt.eyeClosed, x: x, y: y, scale: pixel)
            } else {
                context.draw(CatArt.eyeOpen, x: x, y: y, scale: pixel)
                drawPupil(in: context, eyeX: x, eyeY: y, gaze: pose.gaze)
            }
        }

        if pose.mood == .happy {
            context.draw(CatArt.mouthOpen, x: CatArt.mouth.x, y: top + CatArt.mouth.y, scale: pixel)
            context.draw(CatArt.heart, x: (gridWidth - CatArt.heart.width + 1) / 2, y: 2, scale: pixel)
        }
    }

    /// A 2 x 2 pupil, moved one pixel towards the cursor and kept inside the iris, then the glint on top.
    private static func drawPupil(in context: GraphicsContext, eyeX: Int, eyeY: Int, gaze: PetModel.Gaze) {
        guard let pupil = Palette.colours["k"], let glint = Palette.colours["W"] else { return }
        func fill(_ x: Int, _ y: Int, _ colour: Color) {
            let rect = CGRect(x: CGFloat(eyeX + x) * pixel, y: CGFloat(eyeY + y) * pixel, width: pixel, height: pixel)
            context.fill(Path(rect), with: .color(colour))
        }
        for y in (2 + gaze.y)..<(4 + gaze.y) {
            for x in (2 + gaze.x)..<(4 + gaze.x) where ["G", "g"].contains(CatArt.eyeOpen.pixel(x: x, y: y)) {
                fill(x, y, pupil)
            }
        }
        fill(CatArt.glint.x, CatArt.glint.y, glint)
    }

    private var drag: some Gesture {
        DragGesture()
            .onChanged { value in
                if !isDragging {
                    isDragging = true
                    onDragBegan(value.translation)
                }
                onDragChanged()
            }
            .onEnded { _ in isDragging = false }
    }
}

/// Clicks count only on the cat, not on the empty space above it.
private struct CatHitArea: Shape {
    func path(in rect: CGRect) -> Path {
        let top = CGFloat(CatView.effectsRows) * CatView.pixel
        return Path(CGRect(x: rect.minX, y: rect.minY + top, width: rect.width, height: rect.height - top))
    }
}
