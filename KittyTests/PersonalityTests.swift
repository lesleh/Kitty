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
}
