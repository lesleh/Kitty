import CoreGraphics
import Foundation
import Testing

@testable import Kitty

/// Benjie and Hazel have more frames than the other cats, and their heads are higher when they are held than when they sit.
@MainActor
struct RedrawnCatsTests {
    /// A clip that counts further than the art goes would skip or repeat a step.
    @Test(arguments: Pet.allCases)
    func everyCatWalksAndRunsInAsManyFramesAsItHas(pet: Pet) throws {
        let tuning = try #require(pet.species as? Cat).tuning
        #expect(tuning.steps.frames.count == pet.art.frames(Cat.Animation.walk).count)
        #expect(tuning.zoomiesSteps.frames.count == pet.art.frames(Cat.Animation.run).count)
    }

    @Test func onlyCatsWithTheSameStepsShareABrain() {
        let (ginger, calico, black) = (Pet.gingerCat.species, Pet.calicoCat.species, Pet.blackCat.species)
        #expect(calico.canShareBrain(with: ginger))
        #expect(!ginger.canShareBrain(with: black))
        #expect(!black.canShareBrain(with: calico))
    }

    @Test(arguments: [Pet.gingerCat, .calicoCat], [Cat.Animation.dangle, Cat.Animation.fall])
    func theAppDrawsNoSecondPairOfEyesInTheAir(pet: Pet, animation: AnimationName) {
        #expect(drawn(pet, animation, eyes: .named(Cat.Eyes.fedUp)) == drawn(pet, animation, eyes: nil))
        #expect(
            drawn(pet, Cat.Animation.sit, eyes: .named(Cat.Eyes.fedUp)) != drawn(pet, Cat.Animation.sit, eyes: nil))
    }

    private func drawn(_ pet: Pet, _ animation: AnimationName, eyes: Pose.Eyes?) -> Data? {
        let art = pet.art
        let image = PoseRenderer.image(
            of: Pose(animation: animation, eyes: eyes), art: art, top: art.effectsRows, lift: 0)
        return image.dataProvider?.data as Data?
    }
}
