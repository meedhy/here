import SwiftUI

struct EssentialsView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedEssential: EssentialInfo?
    let city: City

    var body: some View {
        List {
            Section {
                Text("Les informations ci-dessous sont des données de prototype et devront être vérifiées avant utilisation réelle.")
                    .font(.footnote).foregroundStyle(Theme.Colors.textSecondary)
            }
            ForEach(EssentialInfo.Kind.allCases, id: \.self) { kind in
                let items = appState.essentials(in: city).filter { $0.kind == kind }
                if !items.isEmpty {
                    Section(kind.title) {
                        ForEach(items) { item in
                            Button {
                                selectedEssential = item
                                Task { @MainActor in HapticFeedback.selectionChanged() }
                            } label: {
                                HStack(alignment: .top, spacing: Theme.Spacing.medium) {
                                    Image(systemName: item.symbol).foregroundStyle(Theme.Colors.accent).frame(width: 28)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.title).font(.headline).foregroundStyle(.primary)
                                        Text(item.detail).font(.subheadline).foregroundStyle(Theme.Colors.textSecondary)
                                    }
                                    Spacer(minLength: 0)
                                    Image(systemName: "chevron.up").font(.caption.bold()).foregroundStyle(Theme.Colors.textTertiary)
                                }
                                .padding(.vertical, 5)
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.Colors.canvas)
        .navigationTitle("Essentiels")
        .navigationBarTitleDisplayMode(.large)
        .onAppear { HapticFeedback.prepareSelection() }
        .sheet(item: $selectedEssential) { essential in
            EssentialDetailSheet(essential: essential, city: city)
                .presentationDetents([.medium, .large])
                .liquidGlassSheetChrome()
        }
    }
}

#Preview { NavigationStack { EssentialsView(city: MockData.cities[0]) }.environment(AppState.preview) }
