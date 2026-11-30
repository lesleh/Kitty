import Foundation

/// Every frame one pet needs. All frames are 32 x 32 sprite pixels.
struct PetArt {
    /// Sitting, by tail position. `PetModel.tailFrame` indexes this.
    let sitting: [Sprite]
    /// Swat frames by side, played in order. They include the eyes, because the head moves.
    let swatLeft: [Sprite]
    let swatRight: [Sprite]
    let sleeping: [Sprite]
    let walking: [Sprite]
}

/// The pets you can choose from in Settings. Anything that differs between pets hangs off this.
enum Pet: String, CaseIterable, Identifiable {
    case gingerCat
    case calicoCat

    /// The user defaults key for the chosen pet.
    static let storageKey = "pet"

    var id: Self { self }

    var name: String {
        switch self {
        case .gingerCat: "Ginger cat"
        case .calicoCat: "Calico cat"
        }
    }

    var art: PetArt {
        switch self {
        case .gingerCat: CatArt.ginger
        case .calicoCat: CatArt.calico
        }
    }
}
