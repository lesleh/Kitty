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
        // Read the ball here, in the body, so SwiftUI redraws when it moves.
        let yarn = playroom.yarn
        Group {
            if let yarn {
                PixelImage(image: Self.image(of: yarn), scale: PetView.pixel)
            } else {
                Color.clear
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .contentShape(Circle().inset(by: 2))
        .gesture(drag)
    }

    /// The ball turned to match how far it has rolled, with its ground shadow when it is on the ground.
    private static func image(of yarn: Yarn) -> CGImage {
        let frames = ToyArt.yarn
        let turned = Int((yarn.rolled / PetView.pixel).rounded(.down))
        let frame = frames[((turned % frames.count) + frames.count) % frames.count]
        let bitmap = SpriteBitmap(width: frame.width, height: frame.height + 1)
        if yarn.height == 0 {
            bitmap.fill(
                x: shadow.lowerBound, y: frame.height, width: shadow.count, height: 1, with: PoseRenderer.groundShadow)
        }
        bitmap.draw(frame, x: 0, y: 0)
        return bitmap.makeImage()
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
