import SwiftUI
import MapKit

struct RouteDetailView: View {
    @Environment(AppState.self) private var appState
    let route: WalkingRoute
    @State private var camera: MapCameraPosition

    init(route: WalkingRoute) {
        self.route = route
        let center = route.stops.first?.coordinate.clLocationCoordinate2D ?? CLLocationCoordinate2D(latitude: 0, longitude: 0)
        _camera = State(initialValue: .region(.init(center: center, span: .init(latitudeDelta: 0.025, longitudeDelta: 0.025))))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            routeMap
                .ignoresSafeArea(edges: .bottom)
            summarySheet
        }
        .navigationTitle("Parcours")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                SaveButton(id: route.id, kind: .route, cityID: route.cityID)
            }
        }
    }

    private var routeMap: some View {
        Map(position: $camera) {
            MapPolyline(coordinates: route.stops.map(\.coordinate.clLocationCoordinate2D))
                .stroke(Theme.Colors.accent, style: .init(lineWidth: 6, lineCap: .round, lineJoin: .round))
            ForEach(Array(route.stops.enumerated()), id: \.element.id) { index, stop in
                Annotation(stop.name, coordinate: stop.coordinate.clLocationCoordinate2D) {
                    Text("\(index + 1)")
                        .font(.caption.bold()).foregroundStyle(Theme.Colors.onAccent)
                        .frame(width: 30, height: 30)
                        .background(Theme.Colors.accent, in: .circle)
                }
            }
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
        .mapControls { MapCompass(); MapScaleView() }
    }

    private var summarySheet: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            Capsule().fill(.secondary.opacity(0.35)).frame(width: 38, height: 5).frame(maxWidth: .infinity)
            Text(route.title).font(.title2.bold())
            Text(route.subtitle).font(.subheadline).foregroundStyle(Theme.Colors.textSecondary)
            HStack(spacing: Theme.Spacing.large) {
                Label(route.durationText, systemImage: "clock")
                Label(route.distanceText, systemImage: "figure.walk")
                Label("\(route.stops.count) arrêts", systemImage: "mappin.and.ellipse")
            }
            .font(.caption.weight(.semibold))

            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Theme.Spacing.medium) {
                    ForEach(Array(route.stops.enumerated()), id: \.element.id) { index, stop in
                        VStack(alignment: .leading, spacing: 5) {
                            Text("\(index + 1)").font(.caption.bold()).foregroundStyle(Theme.Colors.accent)
                            Text(stop.name).font(.subheadline.bold()).lineLimit(2)
                            Text(stop.note).font(.caption).foregroundStyle(Theme.Colors.textSecondary).lineLimit(3)
                        }
                        .frame(width: 150, alignment: .topLeading)
                    }
                }
            }
            .scrollIndicators(.hidden)

            PrimaryButton(title: "Ouvrir le départ dans Plans", symbol: "arrow.triangle.turn.up.right.diamond.fill") {
                openStartInMaps()
            }
        }
        .padding(Theme.Spacing.large)
        .cardSurface(radius: Theme.Radius.large)
        .padding(Theme.Spacing.small)
    }

    private func openStartInMaps() {
        guard let first = route.stops.first else { return }
        let item = MKMapItem(location: CLLocation(latitude: first.coordinate.latitude, longitude: first.coordinate.longitude), address: nil)
        item.name = first.name
        item.openInMaps()
    }
}

#Preview { NavigationStack { RouteDetailView(route: MockData.routes[0]) }.environment(AppState.preview) }
