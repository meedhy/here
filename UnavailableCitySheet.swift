import SwiftUI

struct UnavailableCitySheet: View {
    let place: LocatedPlace
    @State private var hasRequestedCity = false

    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.Spacing.large) {
                Spacer(minLength: Theme.Spacing.small)

                Image(systemName: hasRequestedCity ? "checkmark.circle.fill" : "map.circle")
                    .font(.system(size: 48, weight: .medium))
                    .foregroundStyle(hasRequestedCity ? Theme.Colors.location : Theme.Colors.accent)
                    .contentTransition(.symbolEffect(.replace))

                VStack(spacing: Theme.Spacing.small) {
                    Text(hasRequestedCity ? "Demande enregistrée" : "Guide bientôt disponible")
                        .font(.title3.bold())

                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(Theme.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }

                Button {
                    guard !hasRequestedCity else { return }
                    withAnimation(Theme.Motion.standard) { hasRequestedCity = true }
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                } label: {
                    HStack {
                        Text(hasRequestedCity ? "Merci, c’est noté" : "Je veux des infos sur \(place.displayName)")
                        Spacer()
                        Image(systemName: hasRequestedCity ? "checkmark" : "bell.badge")
                    }
                    .frame(maxWidth: .infinity, minHeight: 50)
                }
                .brandGlassProminentButton()
                .font(.subheadline.weight(.semibold))
                .disabled(hasRequestedCity)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, Theme.Spacing.large)
            .padding(.bottom, Theme.Spacing.large)
            .foregroundStyle(Theme.Colors.ink)
            .navigationTitle(place.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }

    private var message: String {
        if hasRequestedCity {
            return "Votre intérêt pour \(place.displayName) sera pris en compte lors des prochaines villes ajoutées."
        }
        return "Nous n’avons pas encore de guide pour \(place.displayName). Signalez votre intérêt pour nous aider à prioriser cette ville."
    }
}

#Preview {
    UnavailableCitySheet(
        place: LocatedPlace(
            coordinate: Coordinate(latitude: 45.764, longitude: 4.8357),
            cityName: "Lyon",
            countryName: "France"
        )
    )
}
