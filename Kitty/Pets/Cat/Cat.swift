import Foundation

/// A cat: sits, wanders, naps, reacts to a pat, purrs, swats at a moving cursor and plays with yarn.
struct Cat: Species {
    var tuning = CatTuning()

    var hop: Hop { tuning.hop }

    /// The dangling frames, as tools/art/cat/dangling.py draws them: 2 leans and 3 swings each way. Each step
    /// stands for 12 degrees of the body's swing and 20 of the legs', wider than the art draws, so a lively
    /// swing still fits in the frames.
    static let dangling = Held.Looks(
        animation: Animation.dangle, leans: 2, swings: 3, leanStep: 12 * .pi / 180, swingStep: 20 * .pi / 180,
        eyes: Eyes.fedUp)

    func makeBrain(now: Date = .now, random: Randomness = Randomness()) -> Brain {
        Brain(
            actions: [
                Idle(),
                Held(looks: Self.dangling, tuning: tuning.dangle),
                Fall(animation: Animation.fall, flail: tuning.flail, eyes: .open(Gaze(x: 0, y: 1))),
                Land(animation: Animation.crouch, for: tuning.landFor),
                StayOnDock(speed: tuning.walkSpeed, steps: tuning.steps, animation: Animation.walk),
                React(
                    duration: tuning.happyFor,
                    looks: React.Looks(happyEyes: Eyes.happy, openMouth: Mouth.open, heart: Effect.heart)),
                Purr(after: tuning.purrAfter, within: tuning.happyFor, duration: tuning.purrFor),
                Sleep(
                    after: tuning.sleepAfter(at:), spread: tuning.sleepSpread, wakeDelay: tuning.wakeDelay,
                    breathing: tuning.breathing, animation: Animation.sleep, zs: Effect.sleep, random: random),
                Nap(
                    timeBetween: { tuning.timeBetweenNaps[tuning.energy(at: $0)] }, length: tuning.napFor,
                    breathing: tuning.breathing, animation: Animation.sleep, zs: Effect.sleep, random: random),
                MakeRoom(
                    apart: tuning.keepApart, speed: tuning.walkSpeed, steps: tuning.steps, animation: Animation.walk),
                SlapPaws(
                    speed: tuning.walkSpeed,
                    looks: SlapPaws.Looks(
                        walk: Animation.walk, steps: tuning.steps, swatLeft: Animation.swatLeft,
                        swatRight: Animation.swatRight, swat: tuning.swatClip, lunge: tuning.swatLunge)),
                Chase(
                    runSpeed: tuning.fleeSpeed, chaseSpeed: tuning.chaseSpeed, gap: tuning.chaseGap,
                    steps: tuning.zoomiesSteps, animation: Animation.run),
                WakeUp(
                    yawnFor: tuning.yawnFor, stretchFor: tuning.stretchFor,
                    looks: WakeUp.Looks(yawnEyes: Eyes.closed, yawn: Mouth.yawn, stretch: Animation.stretch),
                    random: random),
                Wander(
                    speed: tuning.walkSpeed, radius: tuning.wanderRadius, shortest: tuning.shortestWalk,
                    keepApart: tuning.keepApart, timeBetween: tuning.timeBetweenWalks(at:), steps: tuning.steps,
                    animation: Animation.walk, random: random),
                Swat(
                    zone: tuning.swatZone, clip: tuning.swatClip, lunge: tuning.swatLunge, cooldown: tuning.swatCooldown
                ),
                Groom(clip: tuning.groom, timeBetween: tuning.timeBetweenGrooms, random: random),
                Knead(within: tuning.kneadWithin, after: tuning.kneadAfter, clip: tuning.knead),
                Pounce(
                    zone: tuning.pounceZone, after: tuning.pounceAfter, windUp: tuning.pounceWindUp,
                    leapFor: tuning.pounceLeapFor, height: tuning.pounceHeight, landShort: tuning.pounceLandShort,
                    landFor: tuning.pounceLandFor, cooldown: tuning.pounceCooldown),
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
                Sulk(for: tuning.sulkFor, eyes: Eyes.fedUp, replaces: [Eyes.hunting]),
                TailSwish(clip: tuning.swish, timeBetween: tuning.timeBetweenSwishes, random: random),
                EarTwitch(clip: tuning.earTwitch, timeBetween: tuning.timeBetweenEarTwitches, random: random),
                Blep(duration: tuning.blepFor, timeBetween: tuning.timeBetweenBleps, random: random),
            ],
            transitions: [
                Transition(
                    from: .sit, to: Animation.walk, animation: Animation.standUp, clip: tuning.standUp, staysPut: true),
                Transition(from: Animation.walk, to: .sit, animation: Animation.standUp, clip: tuning.sitDown),
                Transition(from: .sit, to: Animation.sleep, animation: Animation.lieDown, clip: tuning.lieDown),
                Transition(from: Animation.sleep, to: .sit, animation: Animation.lieDown, clip: tuning.getUp),
            ],
            now: now)
    }
}
