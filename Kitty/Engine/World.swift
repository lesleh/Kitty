import CoreGraphics
import Foundation

/// Something that happened to the pet since the last tick.
enum PetEvent: Equatable {
    /// Clicked.
    case petted
    /// A drag started.
    case pickedUp
    /// A drag ended, leaving the pet's centre at `x`.
    case dropped(x: CGFloat)
}

/// Everything the pet senses for one tick. Screen coordinates, y pointing up, as AppKit gives them.
struct World {
    var now: Date
    var cursor: CGPoint
    /// The middle of the pet's eyes.
    var position: CGPoint
    /// Where the pet's centre can be with the whole pet still on screen.
    var onScreenX: ClosedRange<CGFloat>
    var events: [PetEvent] = []
    /// The ball of yarn, while there is one out. It sits on the same ground as the pet.
    var yarn: Yarn?
}
