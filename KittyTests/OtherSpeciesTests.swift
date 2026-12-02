import CoreGraphics
import Foundation
import Testing

@testable import Kitty

/// A made-up behaviour for a pet that is not a cat: run at a moving cursor until close.
/// It proves new behaviours and animations need no changes to the cat or the brain.
private final class Chase: Action {
    static let animation = AnimationName(rawValue: "chase")
    var priority: Int { 40 }

    func wants(_ moment: Moment) -> Bool {
        moment.cursorMoved && abs(moment.cursorOffset.dx) > 20 && abs(moment.cursorOffset.dx) < 400
    }

    func update(_ moment: Moment) -> ActionStep? {
        let dx = moment.cursorOffset.dx
        let step = min(abs(dx), 100 * moment.elapsed)
        return ActionStep(
            pose: Pose(animation: Self.animation, isFlipped: dx < 0), dx: dx < 0 ? -step : step, isLast: abs(dx) <= 20)
    }
}

@MainActor
struct OtherSpeciesTests {
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    private func world(_ seconds: Double, pet: CGFloat, cursor: CGFloat, events: [PetEvent] = []) -> World {
        World(
            now: start + seconds, cursor: CGPoint(x: cursor, y: 100), position: CGPoint(x: pet, y: 100),
            onScreenX: 0...2000, events: events)
    }

    @Test func aNewBehaviourRunsAndMovesThePet() {
        let brain = Brain(actions: [Idle(), Held(), Chase()], details: [], now: start)
        var x: CGFloat = 500
        var cursor: CGFloat = 800
        var chased = false
        for tick in 1...120 {
            cursor += tick % 2 == 0 ? 1 : -1
            x += brain.update(world(Double(tick) / 30, pet: x, cursor: cursor)).dx
            if brain.pose.animation == Chase.animation {
                chased = true
                #expect(!brain.pose.isFlipped)
            }
        }
        #expect(chased)
        #expect(x > 700)
    }

    @Test func beingPickedUpInterruptsIt() {
        let brain = Brain(actions: [Idle(), Held(), Chase()], details: [], now: start)
        _ = brain.update(world(0.1, pet: 500, cursor: 800))
        _ = brain.update(world(0.2, pet: 500, cursor: 801))
        #expect(brain.pose.animation == Chase.animation)
        _ = brain.update(world(0.3, pet: 500, cursor: 802, events: [.pickedUp]))
        #expect(brain.pose.animation == .sit)
    }

    @Test func patsInARowNeverPurrWithoutTheCatsPurr() {
        let looks = React.Looks(happyEyes: "happy", openMouth: "open", heart: "heart")
        let brain = Brain(actions: [Idle(), Held(), React(duration: 1.5, looks: looks)], details: [], now: start)
        for tick in 1...60 {
            let pat = tick % 6 == 0
            _ = brain.update(world(Double(tick) / 30, pet: 500, cursor: 2000, events: pat ? [.petted] : []))
            if tick >= 6 {
                #expect(brain.pose.effects == ["heart"] && brain.pose.mouth == "open" && brain.pose.offsetX == 0)
            }
        }
    }

    @Test func artWithoutAnAnimationFallsBackToSitting() {
        let frames = CatArt.ginger.frames(Chase.animation)
        #expect(frames.count == CatArt.ginger.frames(.sit).count)
    }
}
