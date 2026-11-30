import AppKit
import SwiftUI

struct CatView: View {
    static let faceSize: CGFloat = 140
    static let bubbleHeight: CGFloat = 40
    static let windowSize = CGSize(width: faceSize, height: faceSize + bubbleHeight)
    static let faceCentreFromBottom = faceSize / 2

    let model: PetModel
    let onDragBegan: (CGSize) -> Void
    let onDragChanged: () -> Void

    @State private var isDragging = false

    var body: some View {
        VStack(spacing: 0) {
            bubble
                .frame(height: Self.bubbleHeight)
            face
                .frame(width: Self.faceSize, height: Self.faceSize)
                .contentShape(Ellipse())
                .onTapGesture { model.pet() }
                .gesture(drag)
                .contextMenu {
                    Button("Quit Kitty") { NSApp.terminate(nil) }
                }
                .keyframeAnimator(initialValue: 0.0, trigger: model.petCount) { content, lift in
                    content.offset(y: -lift)
                } keyframes: { _ in
                    CubicKeyframe(18, duration: 0.12)
                    SpringKeyframe(0, duration: 0.4, spring: .bouncy)
                }
        }
        .frame(width: Self.windowSize.width, height: Self.windowSize.height)
        .animation(.easeInOut(duration: 0.2), value: model.mood)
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

    @ViewBuilder private var bubble: some View {
        switch model.mood {
        case .happy:
            Text("meow")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.outline)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(.white, in: Capsule())
                .overlay(Capsule().stroke(Palette.outline, lineWidth: 2))
                .transition(.scale.combined(with: .opacity))
        case .asleep:
            Text("z z z")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
                .transition(.opacity)
        case .awake:
            Color.clear
        }
    }

    private var face: some View {
        ZStack {
            ear(side: -1)
            ear(side: 1)

            Ellipse()
                .fill(Palette.fur)
                .overlay(Ellipse().stroke(Palette.outline, lineWidth: 3))
                .frame(width: 124, height: 104)
                .offset(y: 12)

            HStack(spacing: 24) {
                Eye(mood: model.mood, look: model.look)
                Eye(mood: model.mood, look: model.look)
            }
            .offset(y: 4)

            Muzzle()
                .stroke(Palette.outline, style: StrokeStyle(lineWidth: 2, lineCap: .round))
            Nose()
                .fill(Palette.pink)
        }
    }

    private func ear(side: CGFloat) -> some View {
        ZStack {
            Triangle()
                .fill(Palette.fur)
                .overlay(Triangle().stroke(Palette.outline, style: StrokeStyle(lineWidth: 3, lineJoin: .round)))
            Triangle()
                .fill(Palette.pink)
                .padding(10)
                .offset(y: 4)
        }
        .frame(width: 44, height: 50)
        .rotationEffect(.degrees(20 * side))
        .offset(x: 36 * side, y: -36)
    }
}

private enum Palette {
    static let fur = Color(red: 0.96, green: 0.62, blue: 0.27)
    static let outline = Color(red: 0.33, green: 0.19, blue: 0.09)
    static let pink = Color(red: 0.98, green: 0.66, blue: 0.70)
}

private struct Eye: View {
    let mood: PetModel.Mood
    let look: CGVector

    var body: some View {
        Group {
            switch mood {
            case .awake:
                ZStack {
                    Ellipse().fill(.white)
                    Circle()
                        .fill(.black)
                        .frame(width: 13, height: 13)
                        .offset(x: look.dx * 6, y: look.dy * 8)
                }
                .clipShape(Ellipse())
                .overlay(Ellipse().stroke(Palette.outline, lineWidth: 2))
            case .happy:
                ClosedEye(curvesUp: true)
                    .stroke(Palette.outline, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            case .asleep:
                ClosedEye(curvesUp: false)
                    .stroke(Palette.outline, style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
        }
        .frame(width: 26, height: 30)
    }
}

/// An upward "^" for a happy squint, or a downward curve for sleeping.
private struct ClosedEye: Shape {
    let curvesUp: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let y = rect.midY + (curvesUp ? 4 : 0)
        path.move(to: CGPoint(x: rect.minX + 2, y: y))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - 2, y: y),
            control: CGPoint(x: rect.midX, y: y + (curvesUp ? -14 : 10))
        )
        return path
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// A small nose just below the eyes, drawn in the face's 140pt frame.
private struct Nose: Shape {
    func path(in rect: CGRect) -> Path {
        let centre = CGPoint(x: rect.midX, y: rect.midY + 26)
        var path = Path()
        path.move(to: CGPoint(x: centre.x - 6, y: centre.y - 3))
        path.addLine(to: CGPoint(x: centre.x + 6, y: centre.y - 3))
        path.addLine(to: CGPoint(x: centre.x, y: centre.y + 4))
        path.closeSubpath()
        return path
    }
}

/// The "w" mouth and the whiskers, drawn in the face's 140pt frame.
private struct Muzzle: Shape {
    func path(in rect: CGRect) -> Path {
        let centre = CGPoint(x: rect.midX, y: rect.midY + 30)
        var path = Path()

        path.move(to: CGPoint(x: centre.x, y: centre.y))
        path.addQuadCurve(
            to: CGPoint(x: centre.x - 9, y: centre.y + 4), control: CGPoint(x: centre.x - 2, y: centre.y + 7))
        path.move(to: CGPoint(x: centre.x, y: centre.y))
        path.addQuadCurve(
            to: CGPoint(x: centre.x + 9, y: centre.y + 4), control: CGPoint(x: centre.x + 2, y: centre.y + 7))

        for side: CGFloat in [-1, 1] {
            for row: CGFloat in [-1, 0, 1] {
                path.move(to: CGPoint(x: centre.x + 22 * side, y: centre.y - 2 + row * 5))
                path.addLine(to: CGPoint(x: centre.x + 66 * side, y: centre.y - 6 + row * 10))
            }
        }
        return path
    }
}
