import Foundation

/// Which way the pupils point, in whole sprite pixels: -1, 0 or 1 on each axis, y pointing down.
struct Gaze: Hashable {
    var x = 0
    var y = 0
}

/// The name of an animation in a pet's art, such as walking. Each species names its own, in the
/// constants generated with its art.
struct AnimationName: Hashable, ExpressibleByStringLiteral {
    let rawValue: String

    init(rawValue: String) { self.rawValue = rawValue }
    init(stringLiteral value: String) { self.init(rawValue: value) }

    /// Sitting still. Every pet's art has it, and it stands in for any animation the art lacks.
    static let sit: AnimationName = "sit"
}

/// The name of eyes or a mouth in a pet's art, such as a happy squint or a yawn.
struct FaceName: Hashable, ExpressibleByStringLiteral {
    let rawValue: String

    init(rawValue: String) { self.rawValue = rawValue }
    init(stringLiteral value: String) { self.init(rawValue: value) }
}

/// The name of something drawn around a pet, such as a heart.
struct EffectName: Hashable, ExpressibleByStringLiteral {
    let rawValue: String

    init(rawValue: String) { self.rawValue = rawValue }
    init(stringLiteral value: String) { self.init(rawValue: value) }
}

/// What to draw this moment, and nothing else. The view draws a pose without knowing why the pet is in it.
struct Pose: Equatable {
    enum Eyes: Equatable {
        /// Open, with the pupils pointing a pixel towards something.
        case open(Gaze)
        /// Any other eyes in the pet's art, such as closed ones.
        case named(FaceName)
    }

    var animation: AnimationName
    var frame = 0
    /// Mirrored left to right, for walking left.
    var isFlipped = false
    /// Eyes drawn over the frame, for animations that leave them to the app. Nil when the frame has its own.
    var eyes: Eyes?
    /// A mouth drawn over the frame's own closed one. Nil leaves the mouth closed.
    var mouth: FaceName?
    var effects: [EffectName] = []
    /// Pixels to raise the effects by, so they can bob up and down.
    var effectsRise = 0
    /// Pixels to shift the pet sideways, for a purring shiver.
    var offsetX = 0
    /// Pixels to raise the pet off the ground, for a leap. The ground shadow stays put.
    var lift = 0
    /// Goes up by one for each hop, so the view can start the hop animation.
    var hops = 0
}
