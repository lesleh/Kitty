import CoreGraphics
import Testing

@testable import Kitty

/// The small things that give the cat character.
@MainActor
struct PersonalityTests {
    @Test func getsTheZoomiesNowAndThen() {
        let sim = PetSim()
        var runs = 0
        var wasRunning = false
        var fastest: CGFloat = 0
        var previousX = sim.x
        sim.run(900, cursor: .farAway) { sim in
            if sim.isRunning {
                if !wasRunning { runs += 1 }
                fastest = max(fastest, abs(sim.x - previousX) / PetSim.tick)
                #expect(sim.allowedX.contains(sim.x))
            }
            wasRunning = sim.isRunning
            previousX = sim.x
        }
        #expect(runs >= 3)
        #expect(fastest > 150)
    }

    @Test func blepsNowAndThenButOnlyWhileSittingStill() {
        let sim = PetSim()
        var bleps = 0
        var wasBlepping = false
        sim.run(600, cursor: .farAway) { sim in
            let blepping = sim.pose.mouth == .tongue
            if blepping {
                #expect(sim.pose.animation == .sit)
                if !wasBlepping { bleps += 1 }
            }
            wasBlepping = blepping
        }
        #expect(bleps >= 3)
    }

    /// The ear-flick frame has the tail at rest, so a twitch never shows the tail mid-swish.
    @Test func twitchesAnEarWithADoubleFlick() {
        let sim = PetSim()
        var sequence = ""
        sim.run(120, cursor: .farAway) { sim in
            if let tail = sim.tailFrame, sequence.last.map(String.init) != String(tail) {
                sequence += String(tail)
            }
        }
        #expect(sequence.contains("0303"))
    }
}
