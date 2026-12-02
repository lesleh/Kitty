import SwiftUI

/// The ball of yarn's window contents: draws the ball, its threads turning as it rolls, and passes on drags.
struct YarnView: View {
    /// The ball, plus a row of sprite pixels underneath for its ground shadow.
    static let size = CGSize(
        width: CGFloat(ToyArt.yarn[0].width) * PetView.pixel, height: CGFloat(ToyArt.yarn[0].height + 1) * PetView.pixel
    )
    /// The columns under the ball that get a ground shadow.
    private static let shadow = 2..<8

    let playroom: Playroom
    let onGrab: () -> Void
    let onDrag: () -> Void
    let onRelease: () -> Void

    @State private var isDragging = false

    var body: some View {
        // Read the ball here, outside the Canvas, so SwiftUI redraws when it moves.
        let yarn = playroom.yarn
        Canvas { context, _ in
            guard let yarn else { return }
            let frames = ToyArt.yarn
            let turned = Int((yarn.rolled / PetView.pixel).rounded(.down))
            let frame = frames[((turned % frames.count) + frames.count) % frames.count]
            if yarn.height == 0 {
                let row = CGFloat(frame.height) * PetView.pixel
                let rect = CGRect(
                    x: CGFloat(Self.shadow.lowerBound) * PetView.pixel, y: row,
                    width: CGFloat(Self.shadow.count) * PetView.pixel, height: PetView.pixel)
                context.fill(Path(rect), with: .color(PoseRenderer.groundShadow))
            }
            context.draw(frame, x: 0, y: 0, scale: PetView.pixel)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .contentShape(Circle().inset(by: 2))
        .gesture(drag)
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { _ in
                if !isDragging {
                    isDragging = true
                    onGrab()
                }
                onDrag()
            }
            .onEnded { _ in
                isDragging = false
                onRelease()
            }
    }
}
