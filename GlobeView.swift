import MapKit
import SwiftUI

struct GlobeCameraCommand: Equatable {
    enum Target: Equatable {
        case world
        case user(Coordinate)
        case region([Coordinate])
        case continent([Coordinate])
    }

    let id = UUID()
    let target: Target

    static func == (lhs: GlobeCameraCommand, rhs: GlobeCameraCommand) -> Bool {
        lhs.id == rhs.id
    }
}

struct GlobeView: View {
    let cities: [City]
    let visitedCityIDs: Set<UUID>
    let userCoordinate: Coordinate?
    let locatedCityID: UUID?
    let cameraCommand: GlobeCameraCommand?
    @Binding var selectedCity: City?
    let onSelectCity: (City) -> Void

    var body: some View {
        ClusteredCityMap(
            cities: cities,
            visitedCityIDs: visitedCityIDs,
            userCoordinate: userCoordinate,
            locatedCityID: locatedCityID,
            cameraCommand: cameraCommand,
            selectedCity: $selectedCity,
            onSelectCity: onSelectCity
        )
        .accessibilityLabel("Carte de \(cities.count) villes")
        .accessibilityHint("Touchez un groupe pour zoomer ou une ville pour l’ouvrir")
    }
}

private struct ClusteredCityMap: UIViewRepresentable {
    let cities: [City]
    let visitedCityIDs: Set<UUID>
    let userCoordinate: Coordinate?
    let locatedCityID: UUID?
    let cameraCommand: GlobeCameraCommand?
    @Binding var selectedCity: City?
    let onSelectCity: (City) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView(frame: .zero)
        let configuration = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        configuration.pointOfInterestFilter = .excludingAll
        mapView.preferredConfiguration = configuration
        mapView.overrideUserInterfaceStyle = .dark
        mapView.isPitchEnabled = false
        mapView.showsCompass = false
        mapView.delegate = context.coordinator
        mapView.register(CityAnnotationView.self, forAnnotationViewWithReuseIdentifier: CityAnnotationView.reuseID)
        mapView.register(ClusterAnnotationView.self, forAnnotationViewWithReuseIdentifier: ClusterAnnotationView.reuseID)
        mapView.register(RegionAnnotationView.self, forAnnotationViewWithReuseIdentifier: RegionAnnotationView.reuseID)
        mapView.register(UserLocationAnnotationView.self, forAnnotationViewWithReuseIdentifier: UserLocationAnnotationView.reuseID)
        mapView.setCamera(Self.worldCamera, animated: false)
        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.synchronizeAnnotations(on: mapView)
        context.coordinator.refreshVisibleAnnotations(on: mapView)
        context.coordinator.applySelection(on: mapView)
        context.coordinator.applyCameraCommand(on: mapView)
    }

    static let worldCamera = MKMapCamera(
        lookingAtCenter: CLLocationCoordinate2D(latitude: 18, longitude: -12),
        fromDistance: 40_000_000,
        pitch: 0,
        heading: 0
    )

    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: ClusteredCityMap
        private var cityAnnotations: [UUID: CityAnnotation] = [:]
        private var regionAnnotations: [RegionAnnotation] = []
        private var regionCities: [City] = []
        private var userAnnotation: UserLocationAnnotation?
        private var lastSelectedCityID: UUID?
        private var lastCameraCommandID: UUID?

        init(parent: ClusteredCityMap) {
            self.parent = parent
        }

        func synchronizeAnnotations(on mapView: MKMapView) {
            let incomingIDs = Set(parent.cities.map(\.id))
            let removed = cityAnnotations.filter { !incomingIDs.contains($0.key) }.map(\.value)
            if !removed.isEmpty {
                mapView.removeAnnotations(removed)
                removed.forEach { cityAnnotations[$0.city.id] = nil }
            }

            let additions = parent.cities.compactMap { city -> CityAnnotation? in
                if let annotation = cityAnnotations[city.id] {
                    annotation.update(city: city)
                    return nil
                }
                let annotation = CityAnnotation(city: city)
                cityAnnotations[city.id] = annotation
                return annotation
            }
            if !additions.isEmpty { mapView.addAnnotations(additions) }

            if regionCities != parent.cities {
                regionCities = parent.cities
                mapView.removeAnnotations(regionAnnotations)
                regionAnnotations = makeRegionAnnotations(from: parent.cities)
                mapView.addAnnotations(regionAnnotations)
            }

            if let coordinate = parent.userCoordinate {
                if let userAnnotation {
                    userAnnotation.coordinate = coordinate.clLocationCoordinate2D
                } else {
                    let annotation = UserLocationAnnotation(coordinate: coordinate.clLocationCoordinate2D)
                    userAnnotation = annotation
                    mapView.addAnnotation(annotation)
                }
            } else if let userAnnotation {
                mapView.removeAnnotation(userAnnotation)
                self.userAnnotation = nil
            }
        }

        func refreshVisibleAnnotations(on mapView: MKMapView) {
            let level = labelLevel(for: mapView)
            for annotation in cityAnnotations.values {
                guard let view = mapView.view(for: annotation) as? CityAnnotationView else { continue }
                configure(view, for: annotation.city)
                view.isHidden = level != .city
                view.setNameVisible(level == .city)
            }
            for annotation in regionAnnotations {
                guard let view = mapView.view(for: annotation) as? RegionAnnotationView else { continue }
                view.isHidden = !annotation.matches(level)
            }
        }

        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            refreshVisibleAnnotations(on: mapView)
        }

        func applySelection(on mapView: MKMapView) {
            let selectedID = parent.selectedCity?.id
            guard selectedID != lastSelectedCityID else { return }
            lastSelectedCityID = selectedID
            refreshVisibleAnnotations(on: mapView)

            guard let city = parent.selectedCity else { return }
            let camera = MKMapCamera(
                lookingAtCenter: city.coordinate.clLocationCoordinate2D,
                fromDistance: 95_000,
                pitch: 0,
                heading: 0
            )
            mapView.setCamera(camera, animated: true)
        }

        func applyCameraCommand(on mapView: MKMapView) {
            guard let command = parent.cameraCommand,
                  command.id != lastCameraCommandID else { return }
            lastCameraCommandID = command.id

            switch command.target {
            case .world:
                mapView.setCamera(ClusteredCityMap.worldCamera, animated: true)
            case .user(let coordinate):
                let distance = parent.locatedCityID == nil ? 850_000.0 : 95_000.0
                let camera = MKMapCamera(
                    lookingAtCenter: coordinate.clLocationCoordinate2D,
                    fromDistance: distance,
                    pitch: 0,
                    heading: 0
                )
                mapView.setCamera(camera, animated: true)
            case .region(let coordinates):
                focus(coordinates, on: mapView)
            case .continent(let coordinates):
                focus(coordinates, on: mapView, minimumDistance: 2_400_000)
            }
        }

        private func focus(
            _ coordinates: [Coordinate],
            on mapView: MKMapView,
            minimumDistance: CLLocationDistance? = nil
        ) {
            guard !coordinates.isEmpty else {
                mapView.setCamera(ClusteredCityMap.worldCamera, animated: true)
                return
            }

            if coordinates.count == 1, let coordinate = coordinates.first {
                let camera = MKMapCamera(
                    lookingAtCenter: coordinate.clLocationCoordinate2D,
                    fromDistance: minimumDistance ?? 420_000,
                    pitch: 0,
                    heading: 0
                )
                mapView.setCamera(camera, animated: true)
                return
            }

            let mapRect = coordinates.reduce(MKMapRect.null) { partial, coordinate in
                let point = MKMapPoint(coordinate.clLocationCoordinate2D)
                return partial.union(MKMapRect(x: point.x, y: point.y, width: 0, height: 0))
            }
            mapView.setVisibleMapRect(
                mapRect,
                edgePadding: UIEdgeInsets(top: 180, left: 80, bottom: 220, right: 80),
                animated: true
            )
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? {
            if let cluster = annotation as? MKClusterAnnotation {
                let view = mapView.dequeueReusableAnnotationView(
                    withIdentifier: ClusterAnnotationView.reuseID,
                    for: cluster
                ) as! ClusterAnnotationView
                view.configure(count: cluster.memberAnnotations.count)
                return view
            }

            if annotation is UserLocationAnnotation {
                return mapView.dequeueReusableAnnotationView(
                    withIdentifier: UserLocationAnnotationView.reuseID,
                    for: annotation
                ) as! UserLocationAnnotationView
            }

            if let region = annotation as? RegionAnnotation {
                let view = mapView.dequeueReusableAnnotationView(
                    withIdentifier: RegionAnnotationView.reuseID,
                    for: region
                ) as! RegionAnnotationView
                view.configure(region)
                view.isHidden = !region.matches(labelLevel(for: mapView))
                return view
            }

            guard let cityAnnotation = annotation as? CityAnnotation else { return nil }
            let view = mapView.dequeueReusableAnnotationView(
                withIdentifier: CityAnnotationView.reuseID,
                for: annotation
            ) as! CityAnnotationView
            configure(view, for: cityAnnotation.city)
            return view
        }

        func mapView(_ mapView: MKMapView, didSelect annotation: any MKAnnotation) {
            if let cluster = annotation as? MKClusterAnnotation {
                let mapRect = cluster.memberAnnotations.reduce(MKMapRect.null) { partial, annotation in
                    let point = MKMapPoint(annotation.coordinate)
                    return partial.union(MKMapRect(x: point.x, y: point.y, width: 0, height: 0))
                }
                mapView.setVisibleMapRect(
                    mapRect,
                    edgePadding: UIEdgeInsets(top: 120, left: 72, bottom: 190, right: 72),
                    animated: true
                )
                mapView.deselectAnnotation(cluster, animated: false)
                UISelectionFeedbackGenerator().selectionChanged()
                return
            }

            if let region = annotation as? RegionAnnotation {
                focus(
                    region.cities.map(\.coordinate),
                    on: mapView,
                    minimumDistance: region.kind == .continent ? 2_400_000 : nil
                )
                mapView.deselectAnnotation(region, animated: false)
                UISelectionFeedbackGenerator().selectionChanged()
                return
            }

            guard let city = (annotation as? CityAnnotation)?.city else { return }
            parent.selectedCity = city
            parent.onSelectCity(city)
            UISelectionFeedbackGenerator().selectionChanged()
        }

        private func configure(_ view: CityAnnotationView, for city: City) {
            view.configure(
                cityName: city.name,
                isVisited: parent.visitedCityIDs.contains(city.id),
                isLocated: parent.locatedCityID == city.id,
                isSelected: parent.selectedCity?.id == city.id
            )
        }

        private func labelLevel(for mapView: MKMapView) -> MapLabelLevel {
            let distance = mapView.camera.centerCoordinateDistance
            if distance > 11_000_000 { return .continent }
            if distance > 1_200_000 { return .country }
            return .city
        }

        private func makeRegionAnnotations(from cities: [City]) -> [RegionAnnotation] {
            let continents = Dictionary(grouping: cities, by: \.continent).map { continent, cities in
                RegionAnnotation(kind: .continent, name: continent.title, cities: cities)
            }
            let countries = Dictionary(grouping: cities, by: \.country).map { country, cities in
                RegionAnnotation(kind: .country, name: country, cities: cities)
            }
            return continents + countries
        }
    }
}

private enum MapLabelLevel {
    case continent
    case country
    case city
}

private final class RegionAnnotation: NSObject, MKAnnotation {
    enum Kind {
        case continent
        case country
    }

    let kind: Kind
    let name: String
    let cities: [City]
    dynamic var coordinate: CLLocationCoordinate2D
    var title: String? { name }
    var subtitle: String? { "\(cities.count) ville\(cities.count > 1 ? "s" : "")" }

    init(kind: Kind, name: String, cities: [City]) {
        self.kind = kind
        self.name = name
        self.cities = cities
        let count = max(Double(cities.count), 1)
        coordinate = CLLocationCoordinate2D(
            latitude: cities.reduce(0) { $0 + $1.coordinate.latitude } / count,
            longitude: cities.reduce(0) { $0 + $1.coordinate.longitude } / count
        )
        super.init()
    }

    func matches(_ level: MapLabelLevel) -> Bool {
        switch (kind, level) {
        case (.continent, .continent), (.country, .country): true
        default: false
        }
    }
}

private final class CityAnnotation: NSObject, MKAnnotation {
    private(set) var city: City
    dynamic var coordinate: CLLocationCoordinate2D
    var title: String? { city.name }

    init(city: City) {
        self.city = city
        coordinate = city.coordinate.clLocationCoordinate2D
        super.init()
    }

    func update(city: City) {
        guard self.city != city else { return }
        self.city = city
        coordinate = city.coordinate.clLocationCoordinate2D
    }
}

private final class UserLocationAnnotation: NSObject, MKAnnotation {
    dynamic var coordinate: CLLocationCoordinate2D

    init(coordinate: CLLocationCoordinate2D) {
        self.coordinate = coordinate
        super.init()
    }
}

private final class CityAnnotationView: MKAnnotationView {
    static let reuseID = "city"
    private let symbolView = UIImageView()
    private let nameLabel = UILabel()

    override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        frame = CGRect(x: 0, y: 0, width: 38, height: 38)
        centerOffset = .zero
        collisionMode = .circle
        clusteringIdentifier = "city"
        canShowCallout = false
        layer.cornerRadius = 19
        layer.borderWidth = 2
        layer.borderColor = UIColor.white.withAlphaComponent(0.9).cgColor
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.28
        layer.shadowRadius = 5
        layer.shadowOffset = CGSize(width: 0, height: 3)

        symbolView.contentMode = .center
        symbolView.tintColor = .white
        symbolView.frame = bounds
        addSubview(symbolView)

        nameLabel.frame = CGRect(x: -41, y: 43, width: 120, height: 24)
        nameLabel.textAlignment = .center
        nameLabel.textColor = .white
        nameLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        nameLabel.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        nameLabel.layer.cornerRadius = 12
        nameLabel.clipsToBounds = true
        nameLabel.isHidden = true
        addSubview(nameLabel)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(cityName: String, isVisited: Bool, isLocated: Bool, isSelected: Bool) {
        let color: UIColor = isLocated ? .systemBlue : (isVisited ? .systemGreen : .systemOrange)
        backgroundColor = color
        symbolView.image = UIImage(
            systemName: isLocated ? "location.fill" : (isVisited ? "checkmark" : "sparkles"),
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        )
        nameLabel.text = cityName
        displayPriority = isSelected || isLocated ? .required : .defaultHigh
        clusteringIdentifier = isSelected || isLocated ? nil : "city"
        transform = isSelected ? CGAffineTransform(scaleX: 1.16, y: 1.16) : .identity
        accessibilityLabel = cityName
        accessibilityHint = "Ouvre la ville"
    }

    func setNameVisible(_ isVisible: Bool) {
        nameLabel.isHidden = !isVisible
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        transform = .identity
        clusteringIdentifier = "city"
        nameLabel.isHidden = true
    }
}

private final class RegionAnnotationView: MKMarkerAnnotationView {
    static let reuseID = "region"

    override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        canShowCallout = false
        clusteringIdentifier = nil
        displayPriority = .required
        titleVisibility = .visible
        subtitleVisibility = .hidden
        collisionMode = .circle
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(_ region: RegionAnnotation) {
        markerTintColor = region.kind == .continent ? .systemIndigo : .systemTeal
        glyphText = String(region.cities.count)
        titleVisibility = .visible
        accessibilityLabel = "\(region.name), \(region.cities.count) ville\(region.cities.count > 1 ? "s" : "")"
        accessibilityHint = "Zoome sur cette zone"
    }
}

private final class ClusterAnnotationView: MKAnnotationView {
    static let reuseID = "cluster"
    private let countLabel = UILabel()

    override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        frame = CGRect(x: 0, y: 0, width: 48, height: 48)
        collisionMode = .circle
        displayPriority = .required
        backgroundColor = UIColor(named: "BrandTerracotta") ?? .systemOrange
        layer.cornerRadius = 24
        layer.borderWidth = 3
        layer.borderColor = UIColor.white.withAlphaComponent(0.92).cgColor
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.32
        layer.shadowRadius = 7
        layer.shadowOffset = CGSize(width: 0, height: 4)

        countLabel.frame = bounds
        countLabel.textAlignment = .center
        countLabel.textColor = .white
        countLabel.font = .systemFont(ofSize: 15, weight: .bold)
        addSubview(countLabel)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(count: Int) {
        countLabel.text = String(count)
        accessibilityLabel = "\(count) villes"
        accessibilityHint = "Zoome sur ce groupe"
    }
}

private final class UserLocationAnnotationView: MKAnnotationView {
    static let reuseID = "user-location"

    override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        frame = CGRect(x: 0, y: 0, width: 22, height: 22)
        collisionMode = .circle
        displayPriority = .required
        backgroundColor = .systemBlue
        layer.cornerRadius = 11
        layer.borderWidth = 3
        layer.borderColor = UIColor.white.cgColor
        layer.shadowColor = UIColor.systemBlue.cgColor
        layer.shadowOpacity = 0.7
        layer.shadowRadius = 6
        accessibilityLabel = "Votre position"
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

#Preview {
    GlobeView(
        cities: MockData.cities,
        visitedCityIDs: [MockData.marrakechID],
        userCoordinate: nil,
        locatedCityID: nil,
        cameraCommand: nil,
        selectedCity: .constant(nil),
        onSelectCity: { _ in }
    )
}
