import Foundation

/// The pets you can choose from in Settings. Anything that differs between pets hangs off this.
enum Pet: String, CaseIterable, Identifiable {
    case gingerCat
    case calicoCat
    case blackCat
    case brownTabbyCat

    /// The user defaults key for the chosen pet.
    static let storageKey = "pet"
    /// The pet until one is chosen in Settings.
    static let `default` = Pet.gingerCat

    var id: Self { self }

    var name: String {
        switch self {
        case .gingerCat: "Ginger cat"
        case .calicoCat: "Calico cat"
        case .blackCat: "Black cat"
        case .brownTabbyCat: "Brown tabby cat"
        }
    }

    /// The pet chosen in Settings.
    static var current: Pet {
        UserDefaults.standard.string(forKey: storageKey).flatMap(Pet.init(rawValue:)) ?? .default
    }

    var species: any Species {
        switch self {
        case .gingerCat, .calicoCat, .blackCat, .brownTabbyCat: Cat()
        }
    }

    var art: PetArt {
        switch self {
        case .gingerCat: CatArt.ginger
        case .calicoCat: CatArt.calico
        case .blackCat: CatArt.black
        case .brownTabbyCat: CatArt.brownTabby
        }
    }
}
