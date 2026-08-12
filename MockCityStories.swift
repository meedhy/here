import Foundation

enum MockCityStories {
    static func cards(for city: City) -> [CityStoryCard] {
        guard city.slug == "marrakech" else { return genericCards(for: city) }
        return marrakechCards
    }

    static let marrakechCards: [CityStoryCard] = {
        let editorial = ContentSource(
            id: UUID(uuidString: "41000000-0000-0000-0000-000000000001")!,
            name: "Équipe éditoriale Here & Now",
            url: nil
        )
        let unesco = ContentSource(
            id: UUID(uuidString: "41000000-0000-0000-0000-000000000002")!,
            name: "Centre du patrimoine mondial de l’UNESCO",
            url: URL(string: "https://whc.unesco.org/fr/list/331/")
        )
        let verified = Date(timeIntervalSince1970: 1_780_000_000)

        return [
            CityStoryCard(
                id: UUID(uuidString: "40000000-0000-0000-0000-000000000001")!,
                cityID: MockData.marrakechID,
                type: .introduction,
                eyebrow: "MAROC",
                title: "Marrakech",
                body: "Marrakech ne se visite pas vraiment en ligne droite. Le meilleur moyen de la découvrir est de naviguer entre ses quartiers.",
                imageName: nil,
                imageURL: URL(string: "https://images.unsplash.com/photo-1597212618440-806262de4f6b?auto=format&fit=crop&w=1800&q=88"),
                source: editorial,
                sourceType: .editorial,
                verifiedAt: verified,
                priority: 100,
                action: nil,
                coordinates: [],
                isDynamic: false
            ),
            CityStoryCard(
                id: UUID(uuidString: "40000000-0000-0000-0000-000000000002")!,
                cityID: MockData.marrakechID,
                type: .goodToKnow,
                eyebrow: "À SAVOIR",
                title: "Vous allez vous perdre.\nC’est presque le principe.",
                body: "Dans la médina, gardez quelques grands repères en tête plutôt que d’essayer de suivre chaque rue.",
                imageName: nil,
                imageURL: URL(string: "https://unsplash.com/photos/BeMc6A68Mpg/download?force=true&w=1800"),
                source: editorial,
                sourceType: .editorial,
                verifiedAt: verified,
                priority: 90,
                action: nil,
                coordinates: [],
                isDynamic: false
            ),
            CityStoryCard(
                id: UUID(uuidString: "40000000-0000-0000-0000-000000000003")!,
                cityID: MockData.marrakechID,
                type: .localTip,
                eyebrow: "CONSEIL LOCAL",
                title: "À pied d’abord.\nTaxi ensuite.",
                body: "Dans la médina, marcher est souvent plus simple. Pour rejoindre Guéliz ou l’Hivernage, prenez un petit taxi.",
                imageName: nil,
                imageURL: URL(string: "https://unsplash.com/photos/l-5lwEDson8/download?force=true&w=1800"),
                source: editorial,
                sourceType: .editorial,
                verifiedAt: verified,
                priority: 80,
                action: CityStoryAction(title: "Comprendre les taxis", destination: .transportEssential),
                coordinates: [],
                isDynamic: false
            ),
            CityStoryCard(
                id: UUID(uuidString: "40000000-0000-0000-0000-000000000004")!,
                cityID: MockData.marrakechID,
                type: .anecdote,
                eyebrow: "LE SAVIEZ-VOUS ?",
                title: "77 mètres.\nVotre meilleur repère.",
                body: "Le minaret de la Koutoubia domine la ville depuis le XIIᵉ siècle. Quand vous l’apercevez, la médina n’est jamais très loin.",
                imageName: nil,
                imageURL: URL(string: "https://unsplash.com/photos/HaVi2eOrydo/download?force=true&w=1800"),
                source: unesco,
                sourceType: .editorial,
                verifiedAt: verified,
                priority: 70,
                action: nil,
                coordinates: [],
                isDynamic: false
            ),
            CityStoryCard(
                id: UUID(uuidString: "40000000-0000-0000-0000-000000000005")!,
                cityID: MockData.marrakechID,
                type: .orientation,
                eyebrow: "POUR VOUS REPÉRER",
                title: "Médina ici.\nGuéliz là.",
                body: "Médina pour marcher. Guéliz pour respirer et sortir. Hivernage entre jardins, hôtels et soirées.",
                imageName: nil,
                imageURL: URL(string: "https://unsplash.com/photos/YXivlnaree0/download?force=true&w=1800"),
                source: editorial,
                sourceType: .editorial,
                verifiedAt: verified,
                priority: 60,
                action: nil,
                coordinates: [
                    StoryMapPoint(id: UUID(), name: "Médina", detail: "Marcher", coordinate: .init(latitude: 31.629, longitude: -7.989)),
                    StoryMapPoint(id: UUID(), name: "Guéliz", detail: "Cafés · galeries", coordinate: .init(latitude: 31.634, longitude: -8.010)),
                    StoryMapPoint(id: UUID(), name: "Hivernage", detail: "Jardins · soirées", coordinate: .init(latitude: 31.622, longitude: -8.006))
                ],
                isDynamic: false
            )
        ]
    }()

    private static func genericCards(for city: City) -> [CityStoryCard] {
        let neighborhoods = MockData.guides.first { $0.cityID == city.id }?.neighborhoods ?? []
        let firstTip = MockData.guides.first { $0.cityID == city.id }?.tips.first?.text
            ?? "Explorez un quartier à la fois pour mieux comprendre la ville."
        let orientationPoints = neighborhoods.prefix(3).enumerated().map { index, neighborhood in
            StoryMapPoint(
                id: UUID(),
                name: neighborhood.name,
                detail: neighborhood.summary,
                coordinate: .init(
                    latitude: city.coordinate.latitude + Double(index - 1) * 0.012,
                    longitude: city.coordinate.longitude + Double(index - 1) * 0.012
                )
            )
        }

        return [
            CityStoryCard(
                id: UUID(),
                cityID: city.id,
                type: .introduction,
                eyebrow: city.country.uppercased(),
                title: city.name,
                body: city.overview,
                imageName: nil,
                imageURL: nil,
                source: nil,
                sourceType: .editorial,
                verifiedAt: city.metadata.verifiedAt,
                priority: 100,
                action: nil,
                coordinates: [],
                isDynamic: false
            ),
            CityStoryCard(
                id: UUID(),
                cityID: city.id,
                type: .localTip,
                eyebrow: "CONSEIL LOCAL",
                title: "Une zone à la fois.",
                body: firstTip,
                imageName: nil,
                imageURL: nil,
                source: nil,
                sourceType: .editorial,
                verifiedAt: city.metadata.verifiedAt,
                priority: 80,
                action: nil,
                coordinates: [],
                isDynamic: false
            ),
            CityStoryCard(
                id: UUID(),
                cityID: city.id,
                type: .orientation,
                eyebrow: "POUR VOUS REPÉRER",
                title: neighborhoods.prefix(2).map(\.name).joined(separator: ".\n") + ".",
                body: "Trois quartiers pour lire la ville sans transformer la journée en liste de monuments.",
                imageName: nil,
                imageURL: nil,
                source: nil,
                sourceType: .editorial,
                verifiedAt: city.metadata.verifiedAt,
                priority: 60,
                action: nil,
                coordinates: orientationPoints,
                isDynamic: false
            )
        ]
    }
}
