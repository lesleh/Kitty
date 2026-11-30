import Foundation

/// Which way the pupils point, in whole sprite pixels: -1, 0 or 1 on each axis, y pointing down.
struct Gaze: Hashable {
    var x = 0
    var y = 0
}

/// The name of one of a pet's animations, such as sitting or walking.
struct AnimationName: Hashable {
    let rawValue: String

    static let sit = AnimationName(rawValue: "sit")
    static let walk = AnimationName(rawValue: "walk")
    static let sleep = AnimationName(rawValue: "sleep")
    static let swatLeft = AnimationName(rawValue: "swat.left")
    static let swatRight = AnimationName(rawValue: "swat.right")
    /// Running flat out: the walk, played faster.
    static let run = AnimationName(rawValue: "run")
    static let groom = AnimationName(rawValue: "groom")
    static let knead = AnimationName(rawValue: "knead")
    /// Crouched and shifting from side to side before a pounce.
    static let crouch = AnimationName(rawValue: "crouch")
    static let stretch = AnimationName(rawValue: "stretch")
    static let leap = AnimationName(rawValue: "leap")
}

extension AnimationName: ExpressibleByStringLiteral {
    init(stringLiteral value: String) {
        self.init(rawValue: value)
    }
}

/// What to draw this moment, and nothing else. The view draws a pose without knowing why the pet is in it.
struct Pose: Equatable {
    enum Eyes: Equatable {
        case open(Gaze)
        case closed
        case happy
        /// Wide pupils, locked on to something close.
        case hunting
    }

    enum Mouth: Equatable {
        case closed
        case open
        /// Closed, with the tip of the tongue poking out.
        case tongue
        case yawn
    }

    enum Effect: Equatable {
        case heart
        /// A wavy line by the head, for purring.
        case purr
        /// The Zs above a sleeping pet; `rise` lifts them a pixel on each breath.
        case sleepZs(rise: Int)
    }

    var animation: AnimationName
    var frame = 0
    /// Mirrored left to right, for walking left.
    var isFlipped = false
    /// Eyes drawn over the frame, for animations that leave them to the app. Nil when the frame has its own.
    var eyes: Eyes?
    var mouth = Mouth.closed
    var effects: [Effect] = []
    /// Pixels to shift the pet sideways, for a purring shiver.
    var offsetX = 0
    /// Pixels to raise the pet off the ground, for a leap. The ground shadow stays put.
    var lift = 0
    /// Goes up by one for each hop, so the view can start the hop animation.
    var hops = 0
}
