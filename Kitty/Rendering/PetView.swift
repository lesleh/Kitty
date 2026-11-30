import AppKit
import SwiftUI

/// The pet's window contents: draws the model's pose and passes on clicks and drags.
struct PetView: View {
    /// Size of one sprite pixel, in points.
    nonisolated static let pixel: CGFloat = 4
    /// Rows above the pet, for the heart and the Zs.
    static let effectsRows = 10
    static let gridWidth = CatArt.ginger.frames(.sit)[0].width
    static let gridHeight = effectsRows + CatArt.ginger.frames(.sit)[0].height
    static let windowSize = CGSize(width: CGFloat(gridWidth) * pixel, height: CGFloat(gridHeight) * pixel)
    /// Distance from the bottom of the window to the middle of the eyes.
    static let faceCentreFromBottom =
        CGFloat(gridHeight - effectsRows - CatArt.face.eyes[0].y - CatArt.face.eyeOpen.height / 2) * pixel

    let model: PetModel
    let onPet: () -> Void
    let onDragBegan: (CGSize) -> Void
    let onDragChanged: () -> Void
    let onDragEnded: () -> Void

    @State private var isDragging = false
    /// The pet chosen in Settings. Changing it there redraws the pet straight away.
    @AppStorage(Pet.storageKey) private var pet: Pet = .gingerCat

    var body: some View {
        // Read these here, outside the Canvas, so SwiftUI redraws when they change.
        let art = pet.art
        let pose = model.pose

        // The hop is passed into the drawing so only the pet moves: the heart and the
        // ground shadow stay put, and nothing is pushed out of the top of the window.
        KeyframeAnimator(initialValue: 0.0, trigger: pose.hops) { hop in
            // Snap to whole sprite pixels so the hop stays crisp.
            let lift = max(0, Int(hop.rounded()))
            Canvas { context, _ in
                PoseRenderer.draw(pose, art: art, top: Self.effectsRows, lift: lift, scale: Self.pixel, in: context)
            }
        } keyframes: { _ in
            CubicKeyframe(4, duration: 0.12)
            SpringKeyframe(0, duration: 0.4, spring: .bouncy)
        }
        .frame(width: Self.windowSize.width, height: Self.windowSize.height)
        .contentShape(PetHitArea())
        .onTapGesture { onPet() }
        .gesture(drag)
        .contextMenu {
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
    func path(in rect: CGRect) -> Path {
        let top = CGFloat(PetView.effectsRows) * PetView.pixel
        return Path(CGRect(x: rect.minX, y: rect.minY + top, width: rect.width, height: rect.height - top))
    }
}
