import CoreGraphics
import Foundation
import Testing

@testable import Kitty

@MainActor
struct SavedPlacementTests {
    private let dock = Shelf(ground: 88, span: 314...1414)

    private func freshDefaults() -> UserDefaults {
        let name = "KittyTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func remembersASpotOnTheDock() {
        let defaults = freshDefaults()
        SavedPlacement.save(x: 500, for: .gingerCat, on: dock, to: defaults)
        #expect(SavedPlacement.load(for: .gingerCat, on: dock, from: defaults) == 500)
    }

    @Test func staysByTheTrashWhenTheDockGrows() {
        let defaults = freshDefaults()
        SavedPlacement.save(x: 1350, for: .gingerCat, on: dock, to: defaults)
        let grown = Shelf(ground: 88, span: 281...1447)
        #expect(SavedPlacement.load(for: .gingerCat, on: grown, from: defaults) == 1383)
    }

    @Test func staysByTheFinderWhenTheDockShrinks() {
        let defaults = freshDefaults()
        SavedPlacement.save(x: 380, for: .gingerCat, on: dock, to: defaults)
        let shrunk = Shelf(ground: 88, span: 347...1381)
        #expect(SavedPlacement.load(for: .gingerCat, on: shrunk, from: defaults) == 413)
    }

    @Test func hasNothingWhenNothingWasSaved() {
        #expect(SavedPlacement.load(for: .gingerCat, on: dock, from: freshDefaults()) == nil)
    }

    @Test func ignoresAValueOfTheWrongType() {
        let defaults = freshDefaults()
        defaults.set(["end": "middle", "distance": 4], forKey: "catOnDock.gingerCat")
        #expect(SavedPlacement.load(for: .gingerCat, on: dock, from: defaults) == nil)
    }

    @Test func keepsASpotForEachPet() {
        let defaults = freshDefaults()
        SavedPlacement.save(x: 500, for: .gingerCat, on: dock, to: defaults)
        SavedPlacement.save(x: 900, for: .calicoCat, on: dock, to: defaults)
        #expect(SavedPlacement.load(for: .gingerCat, on: dock, from: defaults) == 500)
        #expect(SavedPlacement.load(for: .calicoCat, on: dock, from: defaults) == 900)
    }

    @Test func startsAPetWithNoSpotOfItsOwnWhereTheOnePetWas() {
        let defaults = freshDefaults()
        defaults.set(["end": "left", "distance": 186.0], forKey: "catOnDock")
        #expect(SavedPlacement.load(for: .blackCat, on: dock, from: defaults) == 500)
    }
}
