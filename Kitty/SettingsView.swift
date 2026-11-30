import SwiftUI

/// The Settings window: choose which pet sits on the desktop.
struct SettingsView: View {
    @AppStorage(Pet.storageKey) private var pet: Pet = .gingerCat

    var body: some View {
        Form {
            Section("Pet") {
                HStack(spacing: 12) {
                    ForEach(Pet.allCases) { choice in
                        PetChoice(pet: choice, isSelected: choice == pet) { pet = choice }
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// One pet in the picker: its portrait and name, outlined when chosen.
private struct PetChoice: View {
    let pet: Pet
    let isSelected: Bool
    let choose: () -> Void

    /// Portraits draw each sprite pixel as 3 points.
    private static let scale: CGFloat = 3

    var body: some View {
        Button(action: choose) {
            VStack(spacing: 6) {
                Canvas { context, _ in
                    PoseRenderer.drawPortrait(of: pet.art, scale: Self.scale, in: context)
                }
                .frame(width: 32 * Self.scale, height: 32 * Self.scale)
                Text(pet.name)
                    .font(.callout)
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? Color.accentColor.opacity(0.15) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(
                        isSelected ? Color.accentColor : Color.secondary.opacity(0.3), lineWidth: isSelected ? 2 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(pet.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
