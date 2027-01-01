import Foundation

/// The pets you can choose from in Settings. Anything that differs between pets hangs off this.
enum Pet: String, CaseIterable, Identifiable {
    case gingerCat
    case calicoCat
    case blackCat
    case brownTabbyCat
    case sphynxCat

    /// The user defaults key for the chosen pets: their raw values, in the order chosen, joined by commas.
    static let storageKey = "pets"
    /// The key for the one pet Kitty showed before you could choose more, read until pets are chosen again.
    static let singleStorageKey = "pet"
    /// The pet until one is chosen in Settings.
    static let `default` = Pet.gingerCat
    /// How many pets can be on the desktop at once.
    static let most = 2

    var id: Self { self }

    var name: String {
        switch self {
        case .gingerCat: "Ginger cat"
        case .calicoCat: "Calico cat"
        case .blackCat: "Black cat"
        case .brownTabbyCat: "Brown tabby cat"
        case .sphynxCat: "Sphynx cat"
        }
    }

    /// The pets chosen in Settings, in the order chosen.
    static var chosen: [Pet] {
        let defaults = UserDefaults.standard
        return chosen(stored: defaults.string(forKey: storageKey), single: defaults.string(forKey: singleStorageKey))
    }

    /// The pets in `stored`, or the one in `single` when nothing is stored. Never empty, never more than `most`,
    /// and never the same pet twice.
    static func chosen(stored: String?, single: String?) -> [Pet] {
        let names = stored.map { $0.split(separator: ",").map(String.init) } ?? [single].compactMap { $0 }
        var pets: [Pet] = []
        for pet in names.compactMap(Pet.init(rawValue:)) where !pets.contains(pet) {
            pets.append(pet)
        }
        return pets.isEmpty ? [.default] : Array(pets.suffix(most))
    }

    /// Pets as they are stored.
    static func stored(_ pets: [Pet]) -> String {
        pets.map(\.rawValue).joined(separator: ",")
    }

    /// Turns `pet` on or off. Turning on one too many turns off the pet chosen first. The last pet stays on.
    static func toggling(_ pet: Pet, in chosen: [Pet]) -> [Pet] {
        if chosen.contains(pet) {
            return chosen.count > 1 ? chosen.filter { $0 != pet } : chosen
        }
        return Array((chosen + [pet]).suffix(most))
    }

    var species: any Species {
        switch self {
        case .gingerCat, .calicoCat: Cat(tuning: .smoothSteps)
        case .blackCat, .brownTabbyCat, .sphynxCat: Cat()
        }
    }

    var art: PetArt {
        switch self {
        case .gingerCat: CatArt.ginger
        case .calicoCat: CatArt.calico
        case .blackCat: CatArt.black
        case .brownTabbyCat: CatArt.brownTabby
        case .sphynxCat: CatArt.sphynx
        }
    }
}
