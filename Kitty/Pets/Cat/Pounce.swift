import CoreGraphics
import Foundation

/// A cursor parked a little way off gets stalked: the cat kneels, its ears go back, then further back, its back end
/// wiggles, and it leaps, landing crouched just short of the cursor.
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
    /// Kneeling, flattening the ears and wiggling. Frames index the pounce animation.
    let windUp: Clip
    let leapFor: TimeInterval
    /// How high the leap goes, in sprite pixels.
    let height: Int
    /// How far short of the cursor the cat lands, in points.
    let landShort: CGFloat
    /// How long the cat stays crouched after landing.
    let landFor: TimeInterval
    let cooldown: TimeInterval

    private var startedAt: Date?
    private var nextPounceAt: Date?
    private var isLeft = false
    private var fromX: CGFloat?
    private var toX: CGFloat = 0

    init(
        zone: Zone, after: TimeInterval, windUp: Clip, leapFor: TimeInterval, height: Int, landShort: CGFloat,
        landFor: TimeInterval, cooldown: TimeInterval
    ) {
        self.zone = zone
        self.after = after
        self.windUp = windUp
        self.leapFor = leapFor
        self.height = height
        self.landShort = landShort
        self.landFor = landFor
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
        if let frame = Playback(clip: windUp, startedAt: startedAt ?? moment.now).frame(at: moment.now) {
            return ActionStep(pose: Pose(animation: Cat.Animation.pounce, frame: frame, isFlipped: isLeft))
        }

        // The leap: decide where to land at take-off, then follow an arc there.
        let x = moment.world.position.x
        if fromX == nil {
            fromX = x
            let target = moment.world.cursor.x + (isLeft ? landShort : -landShort)
            toX = target.clamped(to: moment.world.onScreenX)
        }
        let sinceTakeOff = elapsed - windUp.duration
        let progress = min(1, sinceTakeOff / leapFor)
        let wanted = (fromX ?? x) + (toX - (fromX ?? x)) * progress
        if progress >= 1 {
            return ActionStep(
                pose: Pose(animation: Cat.Animation.crouch), dx: wanted - x, isLast: sinceTakeOff >= leapFor + landFor)
        }
        let lift = Int((sin(.pi * progress) * Double(height)).rounded())
        return ActionStep(
            pose: Pose(animation: Cat.Animation.leap, isFlipped: isLeft, lift: lift), dx: wanted - x)
    }

    func stop(_ moment: Moment) {
        nextPounceAt = moment.now + cooldown
    }
}
