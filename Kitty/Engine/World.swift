import CoreGraphics
import Foundation

/// Something that happened to the pet since the last tick.
enum PetEvent: Equatable {
    /// Clicked.
    case petted
    /// A drag started.
    case pickedUp
    /// Back on the ground after a drag, with its centre at `x`.
    case dropped(x: CGFloat)
    /// Let go in the air: it starts to fall.
    case letGo
    /// Came down onto the ground after falling, in the same tick as `dropped`.
    case landed
}

/// Everything the pet senses for one tick. Screen coordinates, y pointing up, as AppKit gives them.
struct World {
    var now: Date
    var cursor: CGPoint
    /// The middle of the pet's eyes.
    var position: CGPoint
    /// Where the pet's centre can be with the whole pet over the Dock.
    var onScreenX: ClosedRange<CGFloat>
    var events: [PetEvent] = []
    /// The ball of yarn, while there is one out. It sits on the same ground as the pet.
    var yarn: Yarn?
    /// Where the pet hangs from while it is carried. It stops at the ends of the Dock, where the cursor can
    /// carry on. Nil uses the cursor.
    var hand: CGPoint?
}
