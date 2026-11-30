import Foundation

/// A cat: sits, wanders, naps, reacts to a pat and swats at a moving cursor.
struct Cat: Species {
    var tuning = CatTuning()

    func makeBrain(now: Date = .now, random: Randomness = Randomness()) -> Brain {
        Brain(
            actions: [
                Idle(),
                Held(),
                React(duration: tuning.happyFor, purrAfter: tuning.purrAfter, purrFor: tuning.purrFor),
                Sleep(after: tuning.sleepAfter(at:), breathing: tuning.breathing),
                WakeUp(yawnFor: tuning.yawnFor, stretchFor: tuning.stretchFor, random: random),
                Wander(
                    speed: tuning.walkSpeed, radius: tuning.wanderRadius, shortest: tuning.shortestWalk,
                    timeBetween: tuning.timeBetweenWalks(at:), steps: tuning.steps, random: random),
                Swat(zone: tuning.swatZone, clip: tuning.swatClip, cooldown: tuning.swatCooldown),
                Groom(clip: tuning.groom, timeBetween: tuning.timeBetweenGrooms, random: random),
                Knead(within: tuning.kneadWithin, after: tuning.kneadAfter, clip: tuning.knead),
                Pounce(
                    zone: tuning.pounceZone, after: tuning.pounceAfter, wiggle: tuning.pounceWiggle,
                    leapFor: tuning.pounceLeapFor, height: tuning.pounceHeight, landShort: tuning.pounceLandShort,
                    cooldown: tuning.pounceCooldown),
                Zoomies(
                    speed: tuning.zoomiesSpeed, radius: tuning.wanderRadius, shortest: tuning.shortestZoom,
                    timeBetween: tuning.timeBetweenZoomies(at:), steps: tuning.zoomiesSteps, random: random),
            ],
            details: [
                LookAtCursor(lookAheadWithin: tuning.lookAheadWithin),
                Blink(clip: tuning.blink, timeBetween: tuning.timeBetweenBlinks, random: random),
                HuntingEyes(within: tuning.huntWithin),
                TailSwish(clip: tuning.swish, timeBetween: tuning.timeBetweenSwishes, random: random),
                EarTwitch(clip: tuning.earTwitch, timeBetween: tuning.timeBetweenEarTwitches, random: random),
                Blep(duration: tuning.blepFor, timeBetween: tuning.timeBetweenBleps, random: random),
            ],
            now: now)
    }
}
