import Foundation

/// The pets you can choose from in Settings. Anything that differs between pets hangs off this.
enum Pet: String, CaseIterable, Identifiable {
    case gingerCat
    case calicoCat
    case blackCat

    /// The user defaults key for the chosen pet.
    static let storageKey = "pet"

    var id: Self { self }

    var name: String {
        switch self {
        case .gingerCat: "Ginger cat"
        case .calicoCat: "Calico cat"
        case .blackCat: "Black cat"
        }
    }

    /// The pet chosen in Settings.
    static var current: Pet {
        UserDefaults.standard.string(forKey: storageKey).flatMap(Pet.init(rawValue:)) ?? .gingerCat
    }

    var species: any Species {
        switch self {
        case .gingerCat, .calicoCat, .blackCat: Cat()
        }
    }

    var art: PetArt {
        switch self {
        case .gingerCat: CatArt.ginger
        case .calicoCat: CatArt.calico
        case .blackCat: CatArt.black
        }
    }
}
