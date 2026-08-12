import SwiftUI
import MapKit

@MainActor
enum HapticFeedback {
    private static let selection = UISelectionFeedbackGenerator()

    static func prepareSelection() {
        selection.prepare()
    }

    static func selectionChanged() {
        selection.selectionChanged()
        selection.prepare()
    }
}

struct SectionHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xSmall) {
            Text(title)
                .font(.title2.bold())
                .fontWidth(.condensed)
            if let subtitle { Text(subtitle).font(.subheadline).foregroundStyle(Theme.Colors.textSecondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct TipCard: View {
    let tip: LocalTip
    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.medium) {
            Image(systemName: tip.symbol).font(.headline).foregroundStyle(Theme.Colors.accent).frame(width: 24)
            Text(tip.text).font(.subheadline)
            Spacer(minLength: 0)
        }
        .padding(.vertical, Theme.Spacing.small)
    }
}

struct TagView: View {
    let text: String
    var body: some View {
        Text(text).font(.caption.weight(.semibold))
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(Color(.tertiarySystemFill), in: .capsule)
    }
}

struct SaveButton: View {
    @Environment(AppState.self) private var appState
    let id: UUID
    let kind: SavedItemKind
    var cityID: UUID? = nil

    var body: some View {
        Button {
            appState.toggleSaved(id, kind: kind, cityID: cityID)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Image(systemName: appState.isSaved(id) ? "bookmark.fill" : "bookmark")
                .frame(width: 42, height: 42)
        }
        .brandGlassButton()
        .accessibilityLabel(appState.isSaved(id) ? "Retirer des enregistrements" : "Enregistrer")
    }
}

struct PrimaryButton: View {
    let title: String
    let symbol: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 50)
        }
        .brandGlassProminentButton()
    }
}

struct EssentialAction: View {
    let essential: EssentialInfo
    var body: some View {
        VStack(spacing: Theme.Spacing.small) {
            Image(systemName: essential.symbol).font(.title2).foregroundStyle(Theme.Colors.accent)
            Text(essential.title).font(.caption.weight(.semibold)).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 78)
        .padding(.horizontal, Theme.Spacing.small)
    }
}

struct MapPreview: View {
    let coordinates: [Coordinate]
    var body: some View {
        Map(initialPosition: mapPosition) {
            if coordinates.count > 1 {
                MapPolyline(coordinates: coordinates.map(\.clLocationCoordinate2D))
                    .stroke(Theme.Colors.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }
            ForEach(Array(coordinates.enumerated()), id: \.offset) { index, coordinate in
                Marker("Étape \(index + 1)", coordinate: coordinate.clLocationCoordinate2D)
                    .tint(Theme.Colors.accent)
            }
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
        .allowsHitTesting(false)
    }

    private var mapPosition: MapCameraPosition {
        guard let first = coordinates.first else { return .automatic }
        return .region(MKCoordinateRegion(center: first.clLocationCoordinate2D, span: .init(latitudeDelta: 0.03, longitudeDelta: 0.03)))
    }
}

struct LoadingCard: View {
    @State private var opacity = 0.45
    var body: some View {
        RoundedRectangle(cornerRadius: Theme.Radius.large)
            .fill(Color(.tertiarySystemFill))
            .frame(height: 250)
            .opacity(opacity)
            .onAppear { withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { opacity = 0.9 } }
            .accessibilityLabel("Chargement")
    }
}

struct AppLoadNotice: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        if let message {
            Button {
                Task { await appState.retryFailedLoads() }
            } label: {
                HStack(spacing: Theme.Spacing.small) {
                    Image(systemName: symbol)
                    Text(message)
                        .font(.footnote.weight(.semibold))
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: Theme.Spacing.small)
                    if appState.isLoading {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                }
                .padding(.horizontal, Theme.Spacing.medium)
                .padding(.vertical, Theme.Spacing.small)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.Colors.ink)
            .background(.regularMaterial, in: .rect(cornerRadius: Theme.Radius.small))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.small)
                    .stroke(Theme.Colors.border, lineWidth: 1)
            }
            .accessibilityHint("Réessaie de charger les informations")
        }
    }

    private var message: String? {
        switch appState.loadStatus {
        case .partial:
            "Certaines informations n’ont pas pu être mises à jour."
        case .failed(let message):
            message
        case .idle, .loading, .loaded:
            nil
        }
    }

    private var symbol: String {
        if case .failed = appState.loadStatus { return "wifi.exclamationmark" }
        return "exclamationmark.triangle"
    }
}
