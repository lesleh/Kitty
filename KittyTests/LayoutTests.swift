import CoreGraphics
import Testing

@testable import Kitty

@MainActor
struct LayoutTests {
    @Test(arguments: Pet.allCases)
    func onlyTheCalicoIsBiggerThanTheRest(pet: Pet) {
        let isCalico = pet == .calicoCat
        #expect(
            PetView.windowSize(for: pet.art)
                == (isCalico ? CGSize(width: 192, height: 184) : CGSize(width: 128, height: 168)))
        #expect(PetView.eyeHeight(for: pet.art) == (isCalico ? 96 : 76))
    }

    /// The eyes stay under the hand and the cat stays in the middle of its window, whatever its size.
    @Test(arguments: Pet.allCases)
    func everyPetIsHeldByTheMiddleOfItsWindow(pet: Pet) throws {
        let hold = try #require(PetView.holdPoint(for: pet.art))
        #expect(abs(hold.x - PetView.windowSize(for: pet.art).width / 2) <= PetView.pixel)
        #expect(hold.y > PetView.eyeHeight(for: pet.art))
    }

    @Test func swappingPetsResizesTheWindowAboutItsMiddle() {
        let shelf = Shelf(ground: 90, span: 300...1500)
        let controller = PetController(pet: .gingerCat, centre: 800, shelf: shelf, screenTop: 1000) { _ in }
        defer { controller.hide() }
        for pet in [Pet.calicoCat, .blackCat] {
            controller.become(pet)
            #expect(controller.frame.size == PetView.windowSize(for: pet.art))
            #expect(controller.centreX == 800)
            #expect(controller.frame.minY == 90)
        }
    }

    @Test func aBiggerPetSwappedInAtTheEndOfTheDockStaysOnIt() {
        let shelf = Shelf(ground: 90, span: 300...1500)
        let controller = PetController(pet: .gingerCat, centre: 1436, shelf: shelf, screenTop: 1000) { _ in }
        defer { controller.hide() }
        controller.become(.calicoCat)
        #expect(controller.frame.maxX == 1500)
    }
}
