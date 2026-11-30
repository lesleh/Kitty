import CoreGraphics
import Foundation
import Testing

@testable import Kitty

@MainActor
struct SavedPlacementTests {
    private let size = CGSize(width: 128, height: 168)
    private let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)

    private func freshDefaults() -> UserDefaults {
        let name = "KittyTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func remembersASpotOnScreen() {
        let defaults = freshDefaults()
        SavedPlacement.save(CGPoint(x: 400, y: 300), to: defaults)
        #expect(SavedPlacement.load(size: size, screens: [screen], from: defaults) == CGPoint(x: 400, y: 300))
    }

    @Test func ignoresASpotNoLongerOnAnyScreen() {
        let defaults = freshDefaults()
        SavedPlacement.save(CGPoint(x: 9000, y: 9000), to: defaults)
        #expect(SavedPlacement.load(size: size, screens: [screen], from: defaults) == nil)
    }

    @Test func keepsASpotOverTheDock() {
        let defaults = freshDefaults()
        SavedPlacement.save(CGPoint(x: 400, y: -40), to: defaults)
        #expect(SavedPlacement.load(size: size, screens: [screen], from: defaults) == CGPoint(x: 400, y: -40))
    }

    @Test func ignoresAValueOfTheWrongType() {
        let defaults = freshDefaults()
        defaults.set(["400", "300"], forKey: "catOrigin")
        #expect(SavedPlacement.load(size: size, screens: [screen], from: defaults) == nil)
    }
}
