import CoreGraphics
import Foundation

/// A cursor parked a little way off gets stalked: a crouch, a wiggle, then a leap that lands just short of it.
final class Pounce: Action {
    /// Where a still cursor gets pounced on, measured from the cat's eyes (y pointing up).
    struct Zone {
        let minX: CGFloat
        let maxX: CGFloat
        let minY: CGFloat
        let maxY: CGFloat
    }

    let zone: Zone
    /// How long the cursor must stay still before the cat commits.
    let after: TimeInterval
    /// The crouch, shifting from side to side. Frames index the crouch animation.
    let wiggle: Clip
    let leapFor: TimeInterval
    /// How high the leap goes, in sprite pixels.
    let height: Int
    /// How far short of the cursor the cat lands, in points.
    let landShort: CGFloat
    let cooldown: TimeInterval

    private var startedAt: Date?
    private var nextPounceAt: Date?
    private var isLeft = false
    private var fromX: CGFloat?
    private var toX: CGFloat = 0

    init(
        zone: Zone, after: TimeInterval, wiggle: Clip, leapFor: TimeInterval, height: Int, landShort: CGFloat,
        cooldown: TimeInterval
    ) {
        self.zone = zone
        self.after = after
        self.wiggle = wiggle
        self.leapFor = leapFor
        self.height = height
        self.landShort = landShort
        self.cooldown = cooldown
    }

    var priority: Int { 45 }

    func notice(_ moment: Moment) {
        if moment.wasDisturbed { nextPounceAt = moment.now + cooldown }
    }

    func wants(_ moment: Moment) -> Bool {
        let offset = moment.cursorOffset
        return !moment.cursorMoved && moment.now >= nextPounceAt ?? .distantPast
            && moment.now.timeIntervalSince(moment.memory.cursorMovedAt) >= after
            && (zone.minX...zone.maxX).contains(abs(offset.dx)) && (zone.minY...zone.maxY).contains(offset.dy)
    }

    func start(_ moment: Moment) {
        startedAt = moment.now
        isLeft = moment.cursorOffset.dx < 0
        fromX = nil
    }

    func update(_ moment: Moment) -> ActionStep? {
        let elapsed = moment.now.timeIntervalSince(startedAt ?? moment.now)
        if let frame = Playback(clip: wiggle, startedAt: startedAt ?? moment.now).frame(at: moment.now) {
            return ActionStep(pose: Pose(animation: Cat.Animation.crouch, frame: frame))
        }

        // The leap: decide where to land at take-off, then follow an arc there.
        let x = moment.world.position.x
        if fromX == nil {
            fromX = x
            let target = moment.world.cursor.x + (isLeft ? landShort : -landShort)
            toX = target.clamped(to: moment.world.onScreenX)
        }
        let progress = min(1, (elapsed - wiggle.duration) / leapFor)
        let wanted = (fromX ?? x) + (toX - (fromX ?? x)) * progress
        let lift = Int((sin(.pi * progress) * Double(height)).rounded())
        return ActionStep(
            pose: Pose(animation: Cat.Animation.leap, isFlipped: isLeft, lift: lift), dx: wanted - x,
            isLast: progress >= 1)
    }

    func stop(_ moment: Moment) {
        nextPounceAt = moment.now + cooldown
    }
}
