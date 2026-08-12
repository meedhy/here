import SwiftUI
import MapKit

struct EssentialDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    let essential: EssentialInfo
    let city: City

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.large) {
                    header
                    status
                    advice
                    actions
                    verificationNote
                }
                .pageMargins()
                .padding(.top, Theme.Spacing.small)
                .padding(.bottom, Theme.Spacing.xLarge)
            }
            .background(Theme.Colors.canvas.opacity(0.84))
            .navigationTitle(essential.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fermer", systemImage: "xmark") { dismiss() }
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: Theme.Spacing.medium) {
            Image(systemName: essential.symbol)
                .font(.title)
                .foregroundStyle(Theme.Colors.onAccent)
                .frame(width: 58, height: 58)
                .background(Theme.Colors.accent, in: .rect(cornerRadius: Theme.Radius.medium))
            VStack(alignment: .leading, spacing: 3) {
                Text(essential.kind.title.uppercased())
                    .font(.caption.bold()).tracking(1).foregroundStyle(Theme.Colors.accent)
                Text(essential.title).font(.title2.bold())
            }
        }
    }

    private var status: some View {
        Label(statusText, systemImage: statusSymbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(statusColor)
            .padding(.horizontal, Theme.Spacing.medium)
            .padding(.vertical, Theme.Spacing.small)
            .background(statusColor.opacity(0.11), in: .capsule)
    }

    private var advice: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.small) {
            Text("Le conseil local").font(.headline)
            Text(adviceText).font(.body).foregroundStyle(Theme.Colors.textSecondary).lineSpacing(3)
        }
    }

    @ViewBuilder private var actions: some View {
        VStack(spacing: Theme.Spacing.small) {
            switch essential.kind {
            case .transport:
                if city.slug == "marrakech" {
                    PrimaryButton(title: "Trouver un taxi à proximité", symbol: "location.fill") {
                        Task { await openNearest(query: "Petit taxi") }
                    }
                    Button {
                        openURL(URL(string: "https://m.uber.com/ul/")!)
                    } label: {
                        Label("Vérifier Uber maintenant", systemImage: "car.side.fill")
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .brandGlassButton()
                } else {
                    PrimaryButton(title: "Transport le plus proche", symbol: "location.fill") {
                        Task { await openNearest(query: "Taxi ou transport public") }
                    }
                }

            case .emergency:
                if city.slug == "marrakech" {
                    PrimaryButton(title: "Appeler la police · 19", symbol: "phone.fill") { call("19") }
                    Button { call("15") } label: {
                        Label("Pompiers / urgence médicale · 15", systemImage: "cross.case.fill")
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .brandGlassButton()
                }

            case .money:
                PrimaryButton(title: "Distributeur le plus proche", symbol: "location.fill") {
                    Task { await openNearest(query: "Distributeur automatique ATM") }
                }

            case .health:
                PrimaryButton(title: "Pharmacie la plus proche", symbol: "location.fill") {
                    Task { await openNearest(query: "Pharmacie") }
                }

            case .connectivity:
                PrimaryButton(title: "Trouver une boutique opérateur", symbol: "location.fill") {
                    Task { await openNearest(query: "Boutique opérateur mobile") }
                }

            case .usefulAddress:
                PrimaryButton(title: "Itinéraire dans Plans", symbol: "arrow.triangle.turn.up.right.diamond.fill") {
                    openDirections()
                }
            }
        }
    }

    private var verificationNote: some View {
        Label("Vérifiez toujours la disponibilité, le tarif et le numéro au moment de l’utilisation.", systemImage: "info.circle")
            .font(.footnote)
            .foregroundStyle(Theme.Colors.textSecondary)
    }

    private var statusText: String {
        guard city.slug == "marrakech" else {
            switch essential.kind {
            case .transport: return "Recherche locale autour de \(city.name)"
            case .emergency: return "Information officielle à confirmer localement"
            case .money: return "Recherche selon votre position dans Plans"
            case .health: return "Horaires variables selon le jour"
            case .connectivity: return "Offres variables selon la destination"
            case .usefulAddress: return "Itinéraire prêt à ouvrir dans Plans"
            }
        }
        return switch essential.kind {
        case .transport: "Uber est actif à Marrakech avec des véhicules agréés"
        case .emergency: "Numéros accessibles depuis un téléphone marocain"
        case .money: "Recherche selon votre position dans Plans"
        case .health: "Les pharmacies de garde varient selon le jour"
        case .connectivity: "Cartes SIM disponibles avec passeport"
        case .usefulAddress: "Itinéraire prêt à ouvrir dans Plans"
        }
    }

    private var statusSymbol: String {
        return switch essential.kind {
        case .transport, .money, .connectivity, .usefulAddress: "checkmark.circle.fill"
        case .emergency: "exclamationmark.shield.fill"
        case .health: "cross.circle.fill"
        }
    }

    private var statusColor: Color {
        essential.kind == .emergency ? .red : Theme.Colors.moss
    }

    private var adviceText: String {
        guard city.slug == "marrakech" else { return essential.detail }
        return switch essential.kind {
        case .transport:
            "Pour un petit taxi pris dans la rue, demandez le compteur avant de partir. Uber fonctionne à Marrakech avec des prestataires de transport agréés ; vérifiez toujours la disponibilité dans l’application au moment du trajet."
        case .emergency:
            "En ville, composez le 19 pour la police et le 15 pour les pompiers ou une urgence médicale. Hors agglomération, la Gendarmerie royale est joignable au 177."
        case .money:
            "Préférez un distributeur rattaché à une agence bancaire et refusez la conversion dynamique proposée par la machine si votre banque offre un meilleur taux."
        case .health:
            "Demandez une pharmacie de garde si les pharmacies ordinaires sont fermées. Pour une urgence grave, appelez le 15 et contactez rapidement votre assurance voyage."
        case .connectivity:
            "Achetez votre carte SIM dans une boutique officielle et gardez votre passeport avec vous. Comparez surtout la quantité de données et la durée de validité."
        case .usefulAddress:
            "La gare de Marrakech se trouve dans Guéliz. Prévoyez une marge aux heures de pointe et gardez votre billet accessible avant le contrôle."
        }
    }

    private func call(_ number: String) {
        let cleaned = number.filter { $0.isNumber || $0 == "+" }
        if let url = URL(string: "tel://\(cleaned)") { openURL(url) }
    }

    private func openNearest(query: String) async {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.region = MKCoordinateRegion(
            center: city.coordinate.clLocationCoordinate2D,
            span: .init(latitudeDelta: 0.08, longitudeDelta: 0.08)
        )
        if let result = try? await MKLocalSearch(request: request).start(),
           let item = result.mapItems.first {
            item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
        }
    }

    private func openDirections() {
        guard let coordinate = essential.coordinate else { return }
        let item = MKMapItem(location: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude), address: nil)
        item.name = essential.title
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }
}

#Preview {
    EssentialDetailSheet(essential: MockData.essentials[0], city: MockData.cities[0])
}
