import SwiftUI

/// The Settings window: choose which pets sit on the desktop.
struct SettingsView: View {
    @AppStorage(Pet.storageKey) private var stored: String?
    @AppStorage(Pet.singleStorageKey) private var single: String?

    /// Two pets to a row, so more pets add rows rather than widening the window.
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 2)

    var body: some View {
        Form {
            Section {
                let chosen = Pet.chosen(stored: stored, single: single)
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Pet.allCases) { choice in
                        PetChoice(pet: choice, isSelected: chosen.contains(choice)) {
                            stored = Pet.stored(Pet.toggling(choice, in: chosen))
                        }
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text("Pets")
            } footer: {
                Text("Choose up to \(Pet.most). Choosing another swaps out the one you chose first.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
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
            let size = pet.art.frameSize
            VStack(spacing: 6) {
                Canvas { context, _ in
                    PoseRenderer.drawPortrait(of: pet.art, scale: Self.scale, in: context)
                }
                .frame(width: CGFloat(size.width) * Self.scale, height: CGFloat(size.height) * Self.scale)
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
