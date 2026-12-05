import AppKit
import SwiftUI

/// The pet's window contents: draws the brain's pose and passes on clicks and drags.
struct PetView: View {
    /// Size of one sprite pixel, in points.
    nonisolated static let pixel: CGFloat = 4

    /// The window size for a pet: its frames plus the effects rows above.
    static func windowSize(for art: PetArt) -> CGSize {
        let frame = art.frameSize
        return CGSize(width: CGFloat(frame.width) * pixel, height: CGFloat(art.effectsRows + frame.height) * pixel)
    }

    /// How far above the bottom of the window the middle of the pet's eyes is, for working out where it looks.
    static func eyeHeight(for art: PetArt) -> CGFloat {
        let frame = art.frameSize
        let eyeMiddle = (art.face.eyesAt.first?.y ?? 0) + (art.face.eyesOpen[Gaze()]?.height ?? 0) / 2
        return CGFloat(frame.height - eyeMiddle) * pixel
    }

    /// Where the cursor holds the pet, in points from the bottom-left of the window. Nil when the art has no
    /// hold point.
    static func holdPoint(for art: PetArt) -> CGPoint? {
        guard let at = art.holdAt else { return nil }
        return CGPoint(
            x: (CGFloat(at.x) + 0.5) * pixel, y: (CGFloat(art.frameSize.height - at.y) - 0.5) * pixel)
    }

    let brain: Brain
    let onPet: () -> Void
    let onDragBegan: (CGSize) -> Void
    let onDragChanged: () -> Void
    let onDragEnded: () -> Void
    let onGiveYarn: () -> Void

    @State private var isDragging = false
    /// The pet chosen in Settings. Changing it there redraws the pet straight away.
    @AppStorage(Pet.storageKey) private var pet: Pet = .default

    var body: some View {
        // Read these here, outside the Canvas, so SwiftUI redraws when they change.
        let art = pet.art
        let hop = pet.species.hop
        let pose = brain.pose

        // The hop is passed into the drawing so only the pet moves: the heart and the
        // ground shadow stay put, and nothing is pushed out of the top of the window.
        KeyframeAnimator(initialValue: 0.0, trigger: pose.hops) { height in
            // Snap to whole sprite pixels so the hop stays crisp.
            let lift = max(0, Int(height.rounded()))
            Canvas { context, _ in
                PoseRenderer.draw(pose, art: art, top: art.effectsRows, lift: lift, scale: Self.pixel, in: context)
            }
        } keyframes: { _ in
            CubicKeyframe(hop.height, duration: hop.riseFor)
            SpringKeyframe(0, duration: hop.settleFor, spring: .bouncy)
        }
        .frame(width: Self.windowSize(for: art).width, height: Self.windowSize(for: art).height)
        .contentShape(PetHitArea(top: CGFloat(art.effectsRows) * Self.pixel))
        .onTapGesture { onPet() }
        .gesture(drag)
        .contextMenu {
            Button("Give yarn") { onGiveYarn() }
            Divider()
            Button("Settings…") { SettingsWindow.shared.show() }
            Divider()
            Button("Quit Kitty") { NSApp.terminate(nil) }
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
            .onEnded { _ in
                isDragging = false
                onDragEnded()
            }
    }
}

/// Clicks count only on the pet, not on the empty space above it.
private struct PetHitArea: Shape {
    /// The height of the effects rows, in points.
    let top: CGFloat

    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: rect.minX, y: rect.minY + top, width: rect.width, height: rect.height - top))
    }
}
