import SwiftUI
import MapKit

struct PlaceDetailView: View {
    let place: Place

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.large) {
                DestinationArtwork(style: place.artwork, height: 330)
                    .clipShape(.rect(cornerRadius: Theme.Radius.large))
                VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
                    Text(place.category.title.uppercased()).font(.caption.bold()).tracking(1).foregroundStyle(Theme.Colors.accent)
                    Text(place.name).font(.largeTitle.bold())
                    Text(place.summary).font(.title3).foregroundStyle(Theme.Colors.textSecondary).lineSpacing(3)
                    Divider()
                    detailRow("Quartier", value: place.neighborhood, symbol: "map")
                    detailRow("Adresse", value: place.address, symbol: "mappin")
                    detailRow("Horaires", value: place.hours, symbol: "clock")
                    HStack(spacing: Theme.Spacing.small) {
                        PrimaryButton(title: "Ouvrir dans Plans", symbol: "arrow.triangle.turn.up.right.diamond.fill") { openInMaps() }
                        SaveButton(id: place.id, kind: .place, cityID: place.cityID).controlSize(.large)
                    }
                }
            }
            .pageMargins()
            .padding(.bottom, Theme.Spacing.section)
        }
        .background(Theme.Colors.canvas)
        .navigationTitle(place.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func detailRow(_ title: String, value: String, symbol: String) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.medium) {
            Image(systemName: symbol).foregroundStyle(Theme.Colors.accent).frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption).foregroundStyle(Theme.Colors.textSecondary)
                Text(value).font(.body)
            }
        }
    }

    private func openInMaps() {
        let item = MKMapItem(location: CLLocation(latitude: place.coordinate.latitude, longitude: place.coordinate.longitude), address: nil)
        item.name = place.name
        item.openInMaps()
    }
}

#Preview { NavigationStack { PlaceDetailView(place: MockData.places[0]) }.environment(AppState.preview) }
