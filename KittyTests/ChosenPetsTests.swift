import CoreGraphics
import Testing

@testable import Kitty

@MainActor
struct ChosenPetsTests {
    @Test func startsWithTheDefaultPet() {
        #expect(Pet.chosen(stored: nil, single: nil) == [.gingerCat])
    }

    @Test func keepsThePetChosenBeforeYouCouldChooseTwo() {
        #expect(Pet.chosen(stored: nil, single: "calicoCat") == [.calicoCat])
    }

    @Test func readsTheChosenPetsInOrder() {
        #expect(Pet.chosen(stored: "sphynxCat,blackCat", single: "calicoCat") == [.sphynxCat, .blackCat])
    }

    @Test func ignoresUnknownAndRepeatedPets() {
        #expect(Pet.chosen(stored: "dog,blackCat,blackCat", single: nil) == [.blackCat])
        #expect(Pet.chosen(stored: "dog", single: nil) == [.gingerCat])
    }

    @Test func keepsOnlyTheLatestPetsWhenTooManyAreStored() {
        #expect(Pet.chosen(stored: "gingerCat,blackCat,sphynxCat", single: nil) == [.blackCat, .sphynxCat])
    }

    @Test func storesWhatItReads() {
        let pets: [Pet] = [.brownTabbyCat, .calicoCat]
        #expect(Pet.chosen(stored: Pet.stored(pets), single: nil) == pets)
    }

    @Test func turnsOnASecondPet() {
        #expect(Pet.toggling(.blackCat, in: [.gingerCat]) == [.gingerCat, .blackCat])
    }

    @Test func turnsOffAPet() {
        #expect(Pet.toggling(.gingerCat, in: [.gingerCat, .blackCat]) == [.blackCat])
    }

    @Test func keepsTheLastPetOn() {
        #expect(Pet.toggling(.gingerCat, in: [.gingerCat]) == [.gingerCat])
    }

    @Test func swapsOutThePetChosenFirst() {
        #expect(Pet.toggling(.sphynxCat, in: [.gingerCat, .blackCat]) == [.blackCat, .sphynxCat])
    }

    private let centres: ClosedRange<CGFloat> = 378...1350

    @Test func startsANewPetWhereItWantsWhenThereIsRoom() {
        #expect(Household.spot(near: 800, apartFrom: [1350], by: 128, within: centres) == 800)
    }

    @Test func startsANewPetBesideOneAlreadyThere() {
        #expect(Household.spot(near: 1350, apartFrom: [1350], by: 128, within: centres) == 1222)
    }

    @Test func startsANewPetToTheRightWhenTheLeftIsFull() {
        #expect(Household.spot(near: 378, apartFrom: [400], by: 128, within: centres) == 634)
    }

    @Test func startsANewPetWhereItWantsWhenTheDockIsFull() {
        #expect(Household.spot(near: 400, apartFrom: [400], by: 128, within: 350...450) == 400)
    }
}
