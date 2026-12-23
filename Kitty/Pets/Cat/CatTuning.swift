import CoreGraphics
import Foundation

/// Every number that shapes how the cat behaves, in one place to tune by feel.
struct CatTuning {
    /// How lively the cat is. Like a real cat, it is sleepy at night and livelier in the evening.
    enum Energy {
        case sleepy
        case normal
        case lively
    }

    /// The calendar for telling the time of day. Tests fix it to one time zone.
    var calendar = Calendar.current

    func energy(at date: Date) -> Energy {
        switch calendar.component(.hour, from: date) {
        case 23, 0..<7: .sleepy
        case 18..<23: .lively
        default: .normal
        }
    }

    /// Seconds without cursor movement before the cat curls up.
    func sleepAfter(at date: Date) -> TimeInterval {
        switch energy(at: date) {
        case .sleepy: 8
        case .normal: 20
        case .lively: 30
        }
    }
    /// Each sleep waits `sleepAfter` times a random amount in this range, so two cats doze off apart.
    var sleepSpread: ClosedRange<Double> = 1...2
    /// A sleeping cat wakes a random time in this range after the cursor first moves, so two cats wake apart.
    var wakeDelay: ClosedRange<TimeInterval> = 0...1.5
    /// Time between naps the cat takes while sitting about, even with the cursor busy. No entry for no naps.
    var timeBetweenNaps: [Energy: ClosedRange<TimeInterval>] = [
        .sleepy: 120...360, .normal: 300...900, .lively: 600...1500,
    ]
    var napFor: ClosedRange<TimeInterval> = 40...120
    var breathing = Clip(frameCount: 2, every: 1.4, loops: true)
    /// Sinking down to sleep, and quicker, getting up again. Frames index the lying-down animation.
    var lieDown = Clip(frames: [0, 1], frameTimes: [0.25, 0.3])
    var getUp = Clip(frames: [1, 0], frameTimes: [0.15, 0.15])
    /// On waking: a yawn, then a stretch.
    var yawnFor: TimeInterval = 1.3
    var stretchFor: TimeInterval = 1.6
    /// Hanging from the cursor when picked up: the body swings about once a second, and the looser legs and
    /// tail twice as fast, still swinging after the body settles.
    var dangle = Dangle.Tuning()
    /// How long the cat sulks, fed up, after being put down.
    var sulkFor: TimeInterval = 4
    /// A small hop when patted.
    var hop = Hop(height: 4, riseFor: 0.12, settleFor: 0.4)
    /// How long the happy face lasts after a pat.
    var happyFor: TimeInterval = 1.5
    /// Pats in a row, each before the last one's happy face fades, that start the cat purring.
    var purrAfter = 3
    /// How long purring lasts after the last pat.
    var purrFor: TimeInterval = 3

    var blink = Clip(frames: [0], frameTimes: [0.15])
    var timeBetweenBlinks: ClosedRange<TimeInterval> = 2...6
    /// Inside this distance the cursor is over the face, so the cat looks straight ahead.
    var lookAheadWithin: CGFloat = 40
    /// Pupils widen when the cursor is this close.
    var huntWithin: CGFloat = 150

    /// One swish, as tail positions in the sitting animation: up, rest, down, rest.
    var swish = Clip(frames: [1, 0, 2, 0], frameTimes: [0.18, 0.18, 0.18, 0.18])
    var timeBetweenSwishes: ClosedRange<TimeInterval> = 3...8

    /// A double flick of one ear: the ear-flick sitting frame (3), rest, then the flick again.
    var earTwitch = Clip(frames: [3, 0, 3], frameTimes: [0.12, 0.08, 0.12])
    var timeBetweenEarTwitches: ClosedRange<TimeInterval> = 4...12

    /// A wash: lick, lick, lick, then wipe the cheek and over the ear, twice. Frames index the grooming animation.
    var groom = Clip(
        frames: [0, 1, 0, 1, 0, 1, 2, 3, 2, 3, 2], frameTimes: Array(repeating: 0.22, count: 11))
    var timeBetweenGrooms: ClosedRange<TimeInterval> = 25...70

    /// Kneading: with the cursor resting this close to the eyes for this long, tread and purr.
    var kneadWithin: CGFloat = 45
    var kneadAfter: TimeInterval = 1.5
    var knead = Clip(frameCount: 2, every: 0.3, loops: true)

    /// Pouncing on a cursor parked a little way off: further away than a swat reaches.
    var pounceZone = Pounce.Zone(minX: 130, maxX: 320, minY: -80, maxY: 60)
    var pounceAfter: TimeInterval = 1
    /// Kneel, ears back, ears further back, then the back end wiggles twice.
    var pounceWindUp = Clip(
        frames: [0, 1, 2, 3, 4, 5, 6, 3, 4, 5, 6], frameTimes: [0.2, 0.13, 0.2] + Array(repeating: 0.1, count: 8))
    var pounceLeapFor: TimeInterval = 0.4
    var pounceHeight = 6
    var pounceLandShort: CGFloat = 30
    /// How long the cat stays crouched after landing.
    var pounceLandFor: TimeInterval = 0.25
    var pounceCooldown: TimeInterval = 6

    /// A blep: the tip of the tongue left poking out.
    var blepFor: TimeInterval = 2.5
    var timeBetweenBleps: ClosedRange<TimeInterval> = 40...120

    /// The falling frames, paddling the legs.
    var flail = Clip(frameCount: 2, every: 0.12, loops: true)
    /// How long the cat stays crouched after landing from a drop.
    var landFor: TimeInterval = 0.3

    /// Points a second.
    var walkSpeed: CGFloat = 40
    var steps = Clip(frameCount: 4, every: 0.15, loops: true)
    /// Turning and standing up to walk, and sitting down after. Frames index the standing-up animation.
    var standUp = Clip(frames: [0, 1], frameTimes: [0.1, 0.1])
    var sitDown = Clip(frames: [1, 0], frameTimes: [0.1, 0.1])
    func timeBetweenWalks(at date: Date) -> ClosedRange<TimeInterval> {
        switch energy(at: date) {
        case .sleepy: 16...40
        case .normal: 8...20
        case .lively: 6...14
        }
    }
    var shortestWalk: CGFloat = 80
    /// How far apart two cats' centres stay while sitting: a sitting cat is 25 sprite pixels wide.
    var keepApart: CGFloat = 100
    /// How far either side of home the cat will walk.
    var wanderRadius: CGFloat = 150

    /// Zoomies: a sudden sprint to the far side of home.
    var zoomiesSpeed: CGFloat = 170
    /// The gallop: gathered, then stretched out.
    var zoomiesSteps = Clip(frameCount: 2, every: 0.07, loops: true)
    /// No zoomies at night.
    func timeBetweenZoomies(at date: Date) -> ClosedRange<TimeInterval>? {
        switch energy(at: date) {
        case .sleepy: nil
        case .normal: 90...240
        case .lively: 30...90
        }
    }
    var shortestZoom: CGFloat = 120

    /// Chasing another cat: the runner, then the chaser, a little quicker so it catches up, keeping this far
    /// behind.
    var fleeSpeed: CGFloat = 140
    var chaseSpeed: CGFloat = 160
    var chaseGap: CGFloat = 110

    /// Playing with yarn: run after the ball, bat it when it is low enough, and go home bored after a while.
    /// The ball can rise 112 points, so it is out of reach for a while after each bat. A ball held higher than
    /// that, one cat height, is too high to chase. About one swat in 7 misses.
    var yarn = PlayWithYarn.Tuning(
        runSpeed: 220, walkSpeed: 40, reach: 44, pawReach: 16, jumpReach: 56, chaseHeldBelow: 112,
        batAcross: 150...300, batUp: 200...560, hookWithin: 40, missChance: 0.15, boredAfter: 20...30)

    /// Where the paw can reach: its tip gets 64 points out from the eyes, from 34 points above them to 60
    /// below. A cursor further out is watched, not swatted at.
    var swatZone = Swat.Zone(minX: 24, maxX: 72, minY: -60, maxY: 36)
    /// A quick sink, a held wind-up reared up tall, a fast swipe, then a held follow-through and a settle. The paw
    /// hits 0.21 seconds in, at the start of the swipe frame.
    var swatClip = Clip(frames: [0, 1, 2, 3, 4], frameTimes: [0.08, 0.13, 0.08, 0.15, 0.12])
    /// Back a sprite pixel for the wind-up, 2 forward for the strike and follow-through, then home to settle.
    var swatLunge: [CGFloat] = [-4, -4, 8, 8, 0]
    /// Rest between the end of one swat and the start of the next.
    var swatCooldown: TimeInterval = 0.8
}
