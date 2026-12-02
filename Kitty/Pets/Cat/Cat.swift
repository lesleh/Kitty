import Foundation

/// A cat: sits, wanders, naps, reacts to a pat, purrs, swats at a moving cursor and plays with yarn.
struct Cat: Species {
    var tuning = CatTuning()

    var hop: Hop { tuning.hop }

    func makeBrain(now: Date = .now, random: Randomness = Randomness()) -> Brain {
        Brain(
            actions: [
                Idle(),
                Held(),
                React(
                    duration: tuning.happyFor,
                    looks: React.Looks(happyEyes: Eyes.happy, openMouth: Mouth.open, heart: Effect.heart)),
                Purr(after: tuning.purrAfter, within: tuning.happyFor, duration: tuning.purrFor),
                Sleep(
                    after: tuning.sleepAfter(at:), breathing: tuning.breathing, animation: Animation.sleep,
                    zs: Effect.sleep),
                WakeUp(
                    yawnFor: tuning.yawnFor, stretchFor: tuning.stretchFor,
                    looks: WakeUp.Looks(yawnEyes: Eyes.closed, yawn: Mouth.yawn, stretch: Animation.stretch),
                    random: random),
                Wander(
                    speed: tuning.walkSpeed, radius: tuning.wanderRadius, shortest: tuning.shortestWalk,
                    timeBetween: tuning.timeBetweenWalks(at:), steps: tuning.steps, animation: Animation.walk,
                    random: random),
                Swat(zone: tuning.swatZone, clip: tuning.swatClip, cooldown: tuning.swatCooldown),
                Groom(clip: tuning.groom, timeBetween: tuning.timeBetweenGrooms, random: random),
                Knead(within: tuning.kneadWithin, after: tuning.kneadAfter, clip: tuning.knead),
                Pounce(
                    zone: tuning.pounceZone, after: tuning.pounceAfter, wiggle: tuning.pounceWiggle,
                    leapFor: tuning.pounceLeapFor, height: tuning.pounceHeight, landShort: tuning.pounceLandShort,
                    cooldown: tuning.pounceCooldown),
                PlayWithYarn(
                    tuning: tuning.yarn,
                    looks: PlayWithYarn.Looks(
                        run: tuning.zoomiesSteps, walk: tuning.steps, swat: tuning.swatClip, hitFrame: 2),
                    random: random),
                Zoomies(
                    speed: tuning.zoomiesSpeed, radius: tuning.wanderRadius, shortest: tuning.shortestZoom,
                    timeBetween: tuning.timeBetweenZoomies(at:), steps: tuning.zoomiesSteps, animation: Animation.run,
                    random: random),
            ],
            details: [
                LookAtCursor(lookAheadWithin: tuning.lookAheadWithin),
                Blink(
                    clip: tuning.blink, timeBetween: tuning.timeBetweenBlinks, closedEyes: Eyes.closed, random: random),
                HuntingEyes(within: tuning.huntWithin),
                TailSwish(clip: tuning.swish, timeBetween: tuning.timeBetweenSwishes, random: random),
                EarTwitch(clip: tuning.earTwitch, timeBetween: tuning.timeBetweenEarTwitches, random: random),
                Blep(duration: tuning.blepFor, timeBetween: tuning.timeBetweenBleps, random: random),
            ],
            now: now)
    }
}
