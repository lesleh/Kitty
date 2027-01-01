import CoreGraphics
import Testing

@testable import Kitty

@MainActor
struct LayoutTests {
    @Test(arguments: Pet.allCases)
    func theGingerAndTheCalicoHaveWindowsOfTheirOwnSize(pet: Pet) {
        let (size, eyeHeight): (CGSize, CGFloat) =
            switch pet {
            case .gingerCat: (CGSize(width: 224, height: 208), 72)
            case .calicoCat: (CGSize(width: 240, height: 224), 88)
            default: (CGSize(width: 128, height: 168), 76)
            }
        #expect(PetView.windowSize(for: pet.art) == size)
        #expect(PetView.eyeHeight(for: pet.art) == eyeHeight)
    }

    /// Settings shows two pets to a row, and Benjie's frames have room above him for when he is held.
    @Test func thePortraitLeavesOutTheEmptyRowsAboveThePet() {
        let ginger = PoseRenderer.portrait(of: CatArt.ginger)
        #expect(ginger.width == CatArt.ginger.frameSize.width)
        #expect(ginger.height == PoseRenderer.portrait(of: CatArt.black).height)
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
        for pet in [Pet.calicoCat, .blackCat, .gingerCat] {
            controller.become(pet)
            #expect(controller.frame.size == PetView.windowSize(for: pet.art))
            #expect(controller.centreX == 800)
            #expect(controller.frame.minY == 90)
        }
    }

    @Test func aBiggerPetSwappedInAtTheEndOfTheDockStaysOnIt() {
        let shelf = Shelf(ground: 90, span: 300...1500)
        let controller = PetController(pet: .blackCat, centre: 1436, shelf: shelf, screenTop: 1000) { _ in }
        defer { controller.hide() }
        controller.become(.calicoCat)
        #expect(controller.frame.maxX == 1500)
    }
}
