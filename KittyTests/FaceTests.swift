import CoreGraphics
import Testing

@testable import Kitty

@MainActor
struct FaceTests {
    @Test func blinksBrieflyEveryTwoToSixSeconds() {
        let sim = PetSim()
        var starts: [Double] = []
        var lengths: [Double] = []
        var closedFor = 0.0
        var time = 0.0
        sim.run(60, cursor: .farAway) { sim in
            time += PetSim.tick
            if sim.eyes == .closed {
                if closedFor == 0 { starts.append(time) }
                closedFor += PetSim.tick
            } else if closedFor > 0 {
                lengths.append(closedFor)
                closedFor = 0
            }
        }
        #expect(starts.count >= 8)
        #expect(lengths.allSatisfy { $0 <= 0.2 })
        let gaps = zip(starts.dropFirst(), starts).map { $0 - $1 }
        #expect(gaps.allSatisfy { $0 >= 2 - 0.05 })
    }

    @Test func flicksItsTailUpThenDownEveryFewSeconds() {
        let sim = PetSim()
        var sequence: [Int] = []
        var starts: [Double] = []
        var time = 0.0
        sim.run(60, cursor: .farAway) { sim in
            time += PetSim.tick
            guard let tail = sim.tailFrame else { return }
            if sequence.last != tail {
                if tail == 1 && sequence.last == 0 && (sequence.count < 2 || sequence[sequence.count - 2] != 2) {
                    starts.append(time)
                }
                sequence.append(tail)
            }
        }
        // Every swish is up, rest, down, rest.
        let text = sequence.map(String.init).joined()
        #expect(text.contains("01020"))
        #expect(!text.contains("12") && !text.contains("21"))
        let gaps = zip(starts.dropFirst(), starts).map { $0 - $1 }
        #expect(gaps.allSatisfy { $0 >= 3 - 0.05 })
    }

    @Test(arguments: [
        (CGVector(dx: 300, dy: 0), 1, 0),
        (CGVector(dx: -300, dy: 0), -1, 0),
        (CGVector(dx: 0, dy: 300), 0, -1),
        (CGVector(dx: 0, dy: -300), 0, 1),
        (CGVector(dx: 300, dy: 300), 1, -1),
        (CGVector(dx: -300, dy: -300), -1, 1),
    ])
    func looksTowardsTheCursor(offset: CGVector, x: Int, y: Int) {
        let sim = PetSim()
        sim.run(0.5, cursor: .still(offset))
        #expect(sim.eyes == .open(x: x, y: y))
    }

    @Test func huntingEyesWhenTheCursorIsClose() {
        let sim = PetSim()
        sim.run(0.5, cursor: .still(CGVector(dx: 0, dy: 140)))
        #expect(sim.eyes == .hunting)
    }
}
