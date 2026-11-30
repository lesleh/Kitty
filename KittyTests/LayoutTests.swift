import CoreGraphics
import Testing

@testable import Kitty

@MainActor
struct LayoutTests {
    @Test(arguments: Pet.allCases)
    func everyPetGetsTheSameWindowAndEyeHeight(pet: Pet) {
        #expect(PetView.windowSize(for: pet.art) == CGSize(width: 128, height: 168))
        #expect(PetView.eyeHeight(for: pet.art) == 76)
    }
}
