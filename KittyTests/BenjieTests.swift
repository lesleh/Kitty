import CoreGraphics
import Foundation
import Testing

@testable import Kitty

/// Benjie has more frames than the other cats, and his head is higher when he is held than when he sits.
@MainActor
struct BenjieTests {
    /// A clip that counts further than the art goes would skip or repeat a step.
    @Test(arguments: Pet.allCases)
    func everyCatWalksAndRunsInAsManyFramesAsItHas(pet: Pet) throws {
        let tuning = try #require(pet.species as? Cat).tuning
        #expect(tuning.steps.frames.count == pet.art.frames(Cat.Animation.walk).count)
        #expect(tuning.zoomiesSteps.frames.count == pet.art.frames(Cat.Animation.run).count)
    }

    @Test func onlyCatsWithTheSameStepsShareABrain() {
        let (ginger, calico, black) = (Pet.gingerCat.species, Pet.calicoCat.species, Pet.blackCat.species)
        #expect(calico.canShareBrain(with: black))
        #expect(!ginger.canShareBrain(with: calico))
        #expect(!calico.canShareBrain(with: ginger))
    }

    @Test(arguments: [Cat.Animation.dangle, Cat.Animation.fall])
    func theAppDrawsNoSecondPairOfEyesOnHimInTheAir(animation: AnimationName) {
        #expect(drawn(animation, eyes: .named(Cat.Eyes.fedUp)) == drawn(animation, eyes: nil))
        #expect(drawn(Cat.Animation.sit, eyes: .named(Cat.Eyes.fedUp)) != drawn(Cat.Animation.sit, eyes: nil))
    }

    private func drawn(_ animation: AnimationName, eyes: Pose.Eyes?) -> Data? {
        let art = CatArt.ginger
        let image = PoseRenderer.image(
            of: Pose(animation: animation, eyes: eyes), art: art, top: art.effectsRows, lift: 0)
        return image.dataProvider?.data as Data?
    }
}
