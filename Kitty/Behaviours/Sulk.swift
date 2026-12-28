import Foundation

/// Sulking for a while after being put down: fed-up eyes and a flat mouth while sitting. A pat makes up for it.
final class Sulk: Detail {
    let duration: TimeInterval
    /// The fed-up eyes in the pet's art.
    let eyes: FaceName
    /// The unsmiling mouth in the pet's art, for when nothing else has the mouth.
    let mouth: FaceName
    /// Named eyes it sulks over as well as open ones, such as hunting eyes. Closed eyes, for a blink, stay closed.
    let replaces: [FaceName]
    private var until: Date?

    init(for duration: TimeInterval, eyes: FaceName, mouth: FaceName, replaces: [FaceName]) {
        self.duration = duration
        self.eyes = eyes
        self.mouth = mouth
        self.replaces = replaces
    }

    func adjust(_ pose: inout Pose, _ moment: Moment, isSitting: Bool) {
        if moment.droppedAt != nil { until = moment.now + duration }
        if moment.happened(.petted) { until = nil }
        guard isSitting, let until, moment.now < until else { return }
        if pose.mouth == nil { pose.mouth = mouth }
        switch pose.eyes {
        case .open: pose.eyes = .named(eyes)
        case .named(let name) where replaces.contains(name): pose.eyes = .named(eyes)
        default: break
        }
    }
}
