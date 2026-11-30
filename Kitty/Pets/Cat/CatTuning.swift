import CoreGraphics
import Foundation

/// Every number that shapes how the cat behaves, in one place to tune by feel.
struct CatTuning {
    /// Seconds without cursor movement before the cat curls up.
    var sleepAfter: TimeInterval = 20
    var breathing = Clip(frameCount: 2, every: 1.4, loops: true)
    /// How long the happy face lasts after a pat.
    var happyFor: TimeInterval = 1.5

    var blink = Clip(frames: [0], frameTimes: [0.15])
    var timeBetweenBlinks: ClosedRange<TimeInterval> = 2...6
    /// Inside this distance the cursor is over the face, so the cat looks straight ahead.
    var lookAheadWithin: CGFloat = 40
    /// Pupils widen when the cursor is this close.
    var huntWithin: CGFloat = 150

    /// One swish, as tail positions in the sitting animation: up, rest, down, rest.
    var swish = Clip(frames: [1, 0, 2, 0], frameTimes: [0.18, 0.18, 0.18, 0.18])
    var timeBetweenSwishes: ClosedRange<TimeInterval> = 3...8

    /// Points a second.
    var walkSpeed: CGFloat = 40
    var steps = Clip(frameCount: 4, every: 0.15, loops: true)
    var timeBetweenWalks: ClosedRange<TimeInterval> = 8...20
    var shortestWalk: CGFloat = 80
    /// How far either side of home the cat will walk.
    var wanderRadius: CGFloat = 150

    var swatZone = Swat.Zone(minX: 24, maxX: 120, minY: -70, maxY: 50)
    /// A slow crouch, a fast raise and swipe, then a held follow-through and a settle.
    var swatClip = Clip(frames: [0, 1, 2, 3, 4], frameTimes: [0.14, 0.07, 0.07, 0.16, 0.12])
    /// Rest between the end of one swat and the start of the next.
    var swatCooldown: TimeInterval = 0.8
}

/// How a cat behaves, as actions and details for a `Brain`.
enum CatBehaviour {
    static func brain(tuning: CatTuning = CatTuning(), now: Date = .now, random: Randomness = Randomness()) -> Brain {
        Brain(
            actions: [
                Idle(),
                Held(),
                React(duration: tuning.happyFor),
                Sleep(after: tuning.sleepAfter, breathing: tuning.breathing),
                Wander(
                    speed: tuning.walkSpeed, radius: tuning.wanderRadius, shortest: tuning.shortestWalk,
                    timeBetween: tuning.timeBetweenWalks, steps: tuning.steps, random: random),
                Swat(zone: tuning.swatZone, clip: tuning.swatClip, cooldown: tuning.swatCooldown),
            ],
            details: [
                LookAtCursor(lookAheadWithin: tuning.lookAheadWithin),
                Blink(clip: tuning.blink, timeBetween: tuning.timeBetweenBlinks, random: random),
                HuntingEyes(within: tuning.huntWithin),
                TailSwish(clip: tuning.swish, timeBetween: tuning.timeBetweenSwishes, random: random),
            ],
            now: now)
    }
}
