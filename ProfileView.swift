import SwiftUI

struct ProfileView: View {
    @Environment(AppState.self) private var appState
    @Environment(VisitedCitiesRepository.self) private var visitedRepository

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.section) {
                VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 72))
                        .foregroundStyle(Theme.Colors.textSecondary)
                    Text("Votre façon de voyager").font(.title2.bold())
                    Text("Vos préférences servent uniquement à mieux organiser les guides et les accès utiles.")
                        .font(.body).foregroundStyle(Theme.Colors.textSecondary)
                }

                VStack(spacing: 0) {
                    profileRow("Rythme", detail: "Tranquille", symbol: "figure.walk")
                    Divider().padding(.leading, 50)
                    profileRow("Centres d’intérêt", detail: "À définir", symbol: "sparkles")
                    Divider().padding(.leading, 50)
                    NavigationLink {
                        ExplorerSettingsView()
                    } label: {
                        profileRow("Explorer", detail: "Ordre des accès", symbol: "slider.horizontal.3")
                    }
                    .buttonStyle(.plain)
                    Divider().padding(.leading, 50)
                    profileRow("Accessibilité", detail: "Réglages système", symbol: "accessibility")
                    Divider().padding(.leading, 50)
                    profileRow(
                        "Mon monde",
                        detail: "\(visitedRepository.count) ville\(visitedRepository.count > 1 ? "s" : "")",
                        symbol: "globe.europe.africa"
                    )
                }
                .cardSurface(radius: Theme.Radius.large)

                Text("Here & Now · Prototype iOS 26")
                    .font(.footnote).foregroundStyle(Theme.Colors.textTertiary).frame(maxWidth: .infinity)
            }
            .pageMargins()
            .padding(.top, Theme.Spacing.large)
        }
        .background(Theme.Colors.canvas)
        .navigationTitle("Profil")
        .task { await appState.load() }
    }

    private func profileRow(_ title: String, detail: String, symbol: String) -> some View {
        HStack(spacing: Theme.Spacing.medium) {
            Image(systemName: symbol).foregroundStyle(Theme.Colors.accent).frame(width: 24)
            Text(title)
            Spacer()
            Text(detail).foregroundStyle(Theme.Colors.textSecondary)
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.Colors.textTertiary)
        }
        .padding(Theme.Spacing.medium)
    }
}

#Preview {
    NavigationStack { ProfileView() }
        .environment(AppState.preview)
        .environment(VisitedCitiesRepository.preview)
}
