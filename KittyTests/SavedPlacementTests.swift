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
        SavedPlacement.save(x: 500, on: dock, to: defaults)
        #expect(SavedPlacement.load(on: dock, from: defaults) == 500)
    }

    @Test func staysByTheTrashWhenTheDockGrows() {
        let defaults = freshDefaults()
        SavedPlacement.save(x: 1350, on: dock, to: defaults)
        let grown = Shelf(ground: 88, span: 281...1447)
        #expect(SavedPlacement.load(on: grown, from: defaults) == 1383)
    }

    @Test func staysByTheFinderWhenTheDockShrinks() {
        let defaults = freshDefaults()
        SavedPlacement.save(x: 380, on: dock, to: defaults)
        let shrunk = Shelf(ground: 88, span: 347...1381)
        #expect(SavedPlacement.load(on: shrunk, from: defaults) == 413)
    }

    @Test func hasNothingWhenNothingWasSaved() {
        #expect(SavedPlacement.load(on: dock, from: freshDefaults()) == nil)
    }

    @Test func ignoresAValueOfTheWrongType() {
        let defaults = freshDefaults()
        defaults.set(["end": "middle", "distance": 4], forKey: "catOnDock")
        #expect(SavedPlacement.load(on: dock, from: defaults) == nil)
    }
}
