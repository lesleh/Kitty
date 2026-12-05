import CoreGraphics
import Foundation

/// Swatting at a moving cursor beside the cat, with the paw on that side, then resting before the next swat.
/// Cats swat at things that move, so a cursor that stays still is safe.
final class Swat: Action {
    /// Where a moving cursor gets swatted, measured from the cat's eyes (y pointing up). Closer than `minX`
    /// it is over the face, which is for petting, not swatting.
    struct Zone {
        let minX: CGFloat
        let maxX: CGFloat
        let minY: CGFloat
        let maxY: CGFloat
    }

    let zone: Zone
    let clip: Clip
    let cooldown: TimeInterval
    private var nextSwatAt: Date?
    private var isLeft = false
    private var playback: Playback?

    init(zone: Zone, clip: Clip, cooldown: TimeInterval) {
        self.zone = zone
        self.clip = clip
        self.cooldown = cooldown
    }

    var priority: Int { 50 }

    func notice(_ moment: Moment) {
        // Just put down, it holds a grudge: the next swat comes straight away.
        if moment.droppedAt != nil {
            nextSwatAt = nil
        } else if moment.wasDisturbed {
            nextSwatAt = moment.now + cooldown
        }
    }

    func wants(_ moment: Moment) -> Bool {
        guard moment.cursorMoved, moment.now >= nextSwatAt ?? .distantPast else { return false }
        let offset = moment.cursorOffset
        return (zone.minX...zone.maxX).contains(abs(offset.dx)) && (zone.minY...zone.maxY).contains(offset.dy)
    }

    func start(_ moment: Moment) {
        isLeft = moment.cursorOffset.dx < 0
        playback = Playback(clip: clip, startedAt: moment.now)
    }

    func update(_ moment: Moment) -> ActionStep? {
        guard let frame = playback?.frame(at: moment.now) else { return nil }
        return ActionStep(
            pose: Pose(animation: isLeft ? Cat.Animation.swatLeft : Cat.Animation.swatRight, frame: frame))
    }

    func stop(_ moment: Moment) {
        nextSwatAt = moment.now + cooldown
        playback = nil
    }
}
