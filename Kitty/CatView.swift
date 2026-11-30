import AppKit
import SwiftUI

/// Draws the cat on a grid of square pixels and handles clicks and drags.
struct CatView: View {
    /// Size of one sprite pixel, in points.
    nonisolated static let pixel: CGFloat = 4
    /// Rows above the cat, for the heart and the Zzz.
    static let effectsRows = 10
    static let gridWidth = CatArt.sittingTailUp.width
    static let gridHeight = effectsRows + CatArt.sittingTailUp.height
    static let windowSize = CGSize(width: CGFloat(gridWidth) * pixel, height: CGFloat(gridHeight) * pixel)
    /// Distance from the bottom of the window to the middle of the eyes.
    static let faceCentreFromBottom = CGFloat(gridHeight - effectsRows - CatArt.eyes[0].y - 2) * pixel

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
            tailFrame: model.tailFrame
        )

        Canvas { context, _ in
            Self.paint(pose, in: context)
        }
        .frame(width: Self.windowSize.width, height: Self.windowSize.height)
        .contentShape(CatHitArea())
        .onTapGesture { model.pet() }
        .gesture(drag)
        .contextMenu {
            Button("Quit Kitty") { NSApp.terminate(nil) }
        }
        .keyframeAnimator(initialValue: 0.0, trigger: model.petCount) { content, lift in
            // Snap to whole sprite pixels so the hop stays crisp.
            content.offset(y: -max(0, (lift / Self.pixel).rounded()) * Self.pixel)
        } keyframes: { _ in
            CubicKeyframe(16, duration: 0.12)
            SpringKeyframe(0, duration: 0.4, spring: .bouncy)
        }
    }

    private static func paint(_ pose: Pose, in context: GraphicsContext) {
        let top = effectsRows

        if case .walking = pose.activity {
            let frame = CatArt.walking[pose.stepFrame % CatArt.walking.count]
            context.draw(frame, x: 0, y: top, scale: pixel, flipped: pose.isFacingLeft)
            return
        }

        context.draw(CatArt.sitting[pose.tailFrame], x: 0, y: top, scale: pixel)

        for eye in CatArt.eyes {
            let x = eye.x
            let y = top + eye.y
            switch pose.mood {
            case .happy:
                context.draw(CatArt.happyEye, x: x, y: y, scale: pixel)
            case .asleep:
                context.draw(CatArt.sleepingEye, x: x, y: y, scale: pixel)
            case .awake where pose.isBlinking:
                context.draw(CatArt.blinkingEye, x: x, y: y, scale: pixel)
            case .awake:
                drawPupil(in: context, eye: eye, gaze: pose.gaze)
            }
        }

        switch pose.mood {
        case .happy:
            context.draw(CatArt.heart, x: (gridWidth - CatArt.heart.width) / 2, y: 3, scale: pixel)
        case .asleep:
            context.draw(CatArt.smallZ, x: 22, y: 6, scale: pixel)
            context.draw(CatArt.bigZ, x: 26, y: 1, scale: pixel)
        case .awake:
            break
        }
    }

    /// A 2 x 2 pupil, moved one pixel towards the cursor and clipped to the eye white.
    private static func drawPupil(in context: GraphicsContext, eye: (x: Int, y: Int), gaze: PetModel.Gaze) {
        let left = eye.x + 1 + gaze.x
        let top = eye.y + 1 + gaze.y
        for y in top..<(top + 2) {
            for x in left..<(left + 2) where CatArt.sittingTailUp.pixel(x: x, y: y) == "W" {
                let rect = CGRect(
                    x: CGFloat(x) * pixel,
                    y: CGFloat(effectsRows + y) * pixel,
                    width: pixel,
                    height: pixel
                )
                context.fill(Path(rect), with: .color(.black))
            }
        }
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
