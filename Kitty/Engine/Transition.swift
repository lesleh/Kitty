import Foundation

/// The frames between one animation and another, such as standing up between a sit and a walk.
struct Transition {
    let from: AnimationName
    let to: AnimationName
    /// The animation the clip's frames index.
    let animation: AnimationName
    let clip: Clip
    /// The pet stays where it is until the clip ends, so it does not slide along while getting up.
    var staysPut = false
}

/// Shows the transition, if there is one, when what the pet does changes its animation. The behaviours carry on
/// underneath and know nothing about it. Anything else the pet does cuts it short, and so does a pat.
final class Transitions {
    private let all: [Transition]
    /// What the behaviours last wanted drawn, whatever was shown.
    private var wanted: Pose?
    private var playing: (transition: Transition, playback: Playback, isFlipped: Bool)?

    init(_ all: [Transition]) { self.all = all }

    /// Swaps `pose` for a frame of the transition while one plays. Returns whether the pet must stay put.
    func adjust(_ pose: inout Pose, now: Date) -> Bool {
        let last = wanted ?? pose
        wanted = pose
        if pose.hops != last.hops {
            playing = nil
        } else if pose.animation != last.animation {
            // The pose at one end faces the viewer, so the other end says which way to face.
            let isFlipped = pose.isFlipped || last.isFlipped
            playing = all.first { $0.from == last.animation && $0.to == pose.animation }
                .map { ($0, Playback(clip: $0.clip, startedAt: now), isFlipped) }
        }
        guard let playing, let frame = playing.playback.frame(at: now) else {
            playing = nil
            return false
        }
        pose = Pose(
            animation: playing.transition.animation, frame: frame, isFlipped: playing.isFlipped, hops: pose.hops)
        return playing.transition.staysPut
    }
}
