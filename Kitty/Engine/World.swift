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
    /// The other pets on the desktop.
    var neighbours: [Neighbour] = []
    /// A game with another pet, on the tick it starts: this pet's part in it.
    var game: Game?
}

/// Another pet on the desktop, as this pet sees it.
struct Neighbour: Equatable {
    /// Where its centre is.
    var x: CGFloat
    /// To this pet's left, or level with it and first in the list, so two pets on one spot split up.
    var isOnLeft: Bool
    /// Sitting about with nothing to do, so it can make room too.
    var isIdle: Bool
    /// In the middle of a game with this pet.
    var isPlayingTogether: Bool
}

/// One pet's part in a game two pets play together.
enum Game: Equatable {
    /// Walk to `standAt`, face the partner, and swat at it at each time in `slapsAt`. Over at `endsAt`.
    case slapPaws(standAt: CGFloat, partnerIsRight: Bool, slapsAt: [Date], endsAt: Date)
    /// Run from the partner to each spot in turn.
    case runAway(to: [CGFloat])
    /// Run after the partner until it stops.
    case chase
}
