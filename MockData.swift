import Foundation

// MARK: - Prototype fixtures
// These fixtures make every city usable offline and exercise the same models as
// the remote API. Operational and emergency data stays deliberately generic
// until it has been verified by an editor for the destination.
enum MockData {
    static let marrakechID = cityID(1)
    static let parisID = cityID(2)
    static let kinshasaID = cityID(3)

    private static let profiles = makeProfiles()

    static let cities: [City] = profiles.map(\.city)
    static let places: [Place] = makePlaces()
    static let routes: [WalkingRoute] = makeRoutes()
    static let guides: [CityGuide] = makeGuides()
    static let essentials: [EssentialInfo] = makeEssentials()

    private static func makePlaces() -> [Place] {
        profiles.enumerated().flatMap { profileIndex, profile in
            profile.places.enumerated().map { placeIndex, seed in
                Place(
                    id: stableID("20000000", profileIndex * 100 + placeIndex + 1),
                    cityID: profile.city.id,
                    name: seed.name,
                    category: seed.category,
                    summary: seed.summary,
                    address: seed.address,
                    neighborhood: seed.neighborhood,
                    hours: "Horaires à confirmer",
                    coordinate: seed.coordinate,
                    artwork: seed.artwork,
                    metadata: .editorial
                )
            }
        }
    }

    private static func makeRoutes() -> [WalkingRoute] {
        profiles.enumerated().compactMap { index, profile in
            let cityPlaces = places.filter { $0.cityID == profile.city.id }
            guard !cityPlaces.isEmpty else { return nil }
            let stops = cityPlaces.prefix(4).map {
                RouteStop(id: UUID(), placeID: $0.id, name: $0.name, note: $0.summary, coordinate: $0.coordinate)
            }
            return WalkingRoute(
                id: stableID("30000000", index + 1),
                cityID: profile.city.id,
                title: profile.routeTitle,
                subtitle: profile.routeSubtitle,
                durationMinutes: 130,
                distanceKilometers: 3.2,
                stops: Array(stops),
                metadata: .editorial
            )
        }
    }

    private static func makeGuides() -> [CityGuide] {
        profiles.map { profile in
            let cityPlaces = places.filter { $0.cityID == profile.city.id }
            let route = routes.first { $0.cityID == profile.city.id }
            let areas = profile.neighborhoods.map(\.name)
            let categories = CityCategory.Kind.allCases.map { kind in
                let matching = matchingPlaces(kind: kind, in: cityPlaces)
                return CityCategory(
                    id: UUID(),
                    kind: kind,
                    intro: intro(for: kind, profile: profile),
                    bestAreas: Array(areas.prefix(kind == .nightlife ? 2 : 3)),
                    goodToKnow: profile.tips,
                    caution: caution(for: kind),
                    featuredRouteID: kind == .discover || kind == .walk ? route?.id : nil,
                    placeIDs: Array((matching.isEmpty ? cityPlaces.prefix(2) : matching.prefix(4)).map(\.id)),
                    metadata: .editorial
                )
            }
            return CityGuide(
                id: UUID(),
                cityID: profile.city.id,
                categories: categories,
                neighborhoods: profile.neighborhoods.enumerated().map { index, seed in
                    Neighborhood(
                        id: stableID("50000000", profiles.firstIndex(where: { $0.city.id == profile.city.id })! * 10 + index + 1),
                        name: seed.name,
                        summary: seed.summary,
                        symbol: seed.symbol
                    )
                },
                tips: profile.tips.enumerated().map { index, text in
                    LocalTip(
                        id: stableID("52000000", profiles.firstIndex(where: { $0.city.id == profile.city.id })! * 10 + index + 1),
                        text: text,
                        symbol: index == 0 ? "figure.walk" : "map",
                        metadata: .editorial
                    )
                },
                todayHighlights: Array(cityPlaces.prefix(3).map(\.id)),
                routeIDs: route.map { [$0.id] } ?? []
            )
        }
    }

    private static func makeEssentials() -> [EssentialInfo] {
        profiles.enumerated().flatMap { profileIndex, profile in
            let shared: [(EssentialInfo.Kind, String, String, String, Coordinate?)] = [
                (.transport, profile.transportTitle, profile.transportDetail, "car.fill", nil),
                (.emergency, "Aide et urgences", "Consultez les numéros officiels de la destination au moment du besoin.", "phone.fill", nil),
                (.money, "Distributeur", "Privilégiez un distributeur attenant à une banque et vérifiez les frais avant de confirmer.", "creditcard", profile.city.coordinate),
                (.health, "Pharmacie", "Recherchez une pharmacie ouverte selon votre position et confirmez ses horaires.", "cross.case.fill", profile.city.coordinate),
                (.connectivity, "Carte SIM ou eSIM", "Comparez les offres officielles selon la durée du séjour et la quantité de données.", "antenna.radiowaves.left.and.right", nil),
                (.usefulAddress, profile.stationTitle, profile.stationDetail, "tram.fill", profile.stationCoordinate),
            ]
            return shared.enumerated().map { essentialIndex, item in
                EssentialInfo(
                    id: stableID("60000000", profileIndex * 10 + essentialIndex + 1),
                    cityID: profile.city.id,
                    kind: item.0,
                    title: item.1,
                    detail: item.2,
                    symbol: item.3,
                    coordinate: item.4,
                    metadata: .editorial
                )
            }
        }
    }

    private static func matchingPlaces(kind: CityCategory.Kind, in places: [Place]) -> [Place] {
        places.filter { place in
            switch kind {
            case .discover, .walk: true
            case .eat: [.food, .cafe, .market].contains(place.category)
            case .nightlife: place.category == .nightlife
            case .culture: [.museum, .landmark].contains(place.category)
            case .shopping: [.shop, .market].contains(place.category)
            case .kids: [.garden, .museum].contains(place.category)
            case .essentials: false
            }
        }
    }

    private static func intro(for kind: CityCategory.Kind, profile: CityProfile) -> String {
        switch kind {
        case .discover: "Pour comprendre \(profile.city.name), commencez par un quartier compact puis reliez quelques repères majeurs à pied."
        case .eat: "À \(profile.city.name), alternez marchés, adresses de quartier et tables contemporaines sans multiplier les réservations."
        case .nightlife: "Les ambiances du soir changent beaucoup d’un quartier à l’autre : choisissez votre zone avant de sortir."
        case .walk: "Un parcours court et cohérent révèle mieux la ville qu’une succession de trajets entre monuments."
        case .culture: "Musées, architecture et espaces publics racontent plusieurs époques de \(profile.city.name)."
        case .shopping: "Privilégiez les marchés, ateliers et commerces qui donnent une vraie lecture du quartier."
        case .kids: "Gardez des étapes courtes et alternez visites, parcs et pauses libres."
        case .essentials: "Transport, argent, santé et connexion : les repères utiles avant de commencer la journée."
        }
    }

    private static func caution(for kind: CityCategory.Kind) -> String? {
        switch kind {
        case .nightlife: "Vérifiez votre trajet de retour et les horaires le jour même."
        case .walk: "Adaptez le parcours à la météo et à la fréquentation."
        default: nil
        }
    }

    private static func makeProfiles() -> [CityProfile] {
        [
            profile(
                1, "Marrakech", "Maroc", "Souks, jardins et nuits chaudes.",
                "Marrakech ne se visite pas vraiment en ligne droite. Naviguez entre médina, Guéliz et Hivernage pour comprendre ses rythmes.",
                .terracotta, 31.6295, -7.9811, "28° · Ensoleillé", "Africa/Casablanca",
                neighborhoods: [("Médina", "Dense, historique et imprévisible. À explorer tôt.", "building.2"), ("Guéliz", "Cafés, galeries et vie quotidienne contemporaine.", "cup.and.saucer"), ("Hivernage", "Jardins, hôtels et soirées plus habillées.", "moon.stars")],
                places: [
                    place("Bab Doukkala", .landmark, "Une porte vivante pour entrer doucement dans la médina.", "Bab Doukkala", "Médina", 31.6374, -7.9954, .terracotta),
                    place("Medersa Ben Youssef", .museum, "Bois sculpté, stuc et silence : venez tôt pour les détails.", "Rue Assouel", "Médina", 31.6329, -7.9862, .gold),
                    place("Place des Épices", .market, "Une respiration animée au milieu des souks.", "Rahba Kedima", "Médina", 31.6292, -7.987, .coral),
                    place("Jemaa el-Fna", .landmark, "À traverser en fin d’après-midi puis après la tombée de la nuit.", "Place Jemaa el-Fna", "Médina", 31.6258, -7.9892, .violet),
                    place("Jardin Secret", .garden, "Une pause verte et géométrique au cœur de la médina.", "Rue Mouassine", "Médina", 31.6315, -7.9891, .emerald),
                    place("Musée des Confluences", .museum, "Un ancien palais pour relier arts et histoire locale.", "Dar El Bacha", "Médina", 31.6322, -7.9922, .blue),
                    place("Café des Épices", .cafe, "Une terrasse simple pour observer la place.", "Rahba Kedima", "Médina", 31.6294, -7.9868, .gold),
                    place("Plus61", .food, "Cuisine contemporaine inspirée du Maroc.", "Rue Mohammed el Beqal", "Guéliz", 31.6357, -8.0115, .coral),
                    place("Comptoir Darna", .nightlife, "Une soirée festive dans l’Hivernage.", "Avenue Echouhada", "Hivernage", 31.6219, -8.0065, .violet),
                    place("33 Rue Majorelle", .shop, "Créateurs marocains, objets et mode contemporaine.", "Rue Yves Saint Laurent", "Majorelle", 31.6422, -8.0031, .blue),
                ],
                tips: ["Entrez dans la médina tôt, avant la chaleur et les groupes.", "Gardez quelques grands repères plutôt qu’un itinéraire rue par rue."],
                routeTitle: "Première matinée dans Marrakech", routeSubtitle: "Entrer doucement dans la médina avant la foule.",
                transportTitle: "Petit taxi", transportDetail: "Demandez le compteur avant le départ et confirmez le prix si le compteur n’est pas utilisé.",
                stationTitle: "Gare de Marrakech", stationDetail: "Avenue Hassan II, dans Guéliz.", station: .init(latitude: 31.6308, longitude: -8.0176)
            ),
            profile(
                2, "Paris", "France", "Des quartiers à vivre, pas seulement à voir.",
                "Paris se révèle à hauteur de trottoir : choisissez une rive, traversez quelques quartiers et laissez les cafés rythmer la journée.",
                .blue, 48.8566, 2.3522, "19° · Éclaircies", "Europe/Paris",
                neighborhoods: [("Le Marais", "Hôtels particuliers, galeries et rues très fréquentées.", "building.2"), ("Saint-Germain-des-Prés", "Librairies, cafés et promenades près de la Seine.", "books.vertical"), ("Canal Saint-Martin", "Berges, petites adresses et rythme plus local.", "water.waves")],
                places: [
                    place("Musée du Louvre", .museum, "Des collections immenses : choisissez une aile avant d’entrer.", "Rue de Rivoli", "1er arrondissement", 48.8606, 2.3376, .blue),
                    place("Jardin du Luxembourg", .garden, "Un jardin central pour ralentir entre deux quartiers.", "Rue de Médicis", "6e arrondissement", 48.8462, 2.3372, .emerald),
                    place("Marché des Enfants Rouges", .market, "Un marché couvert compact avec plusieurs cuisines.", "Rue de Bretagne", "Le Marais", 48.8634, 2.3619, .coral),
                    place("Canal Saint-Martin", .landmark, "Marcher le long des écluses pour voir un Paris quotidien.", "Quai de Valmy", "10e arrondissement", 48.871, 2.365, .gold),
                ],
                tips: ["Regroupez vos visites par rive pour limiter les trajets.", "Réservez les grands musées et gardez du temps sans programme."],
                routeTitle: "Paris, des Halles au canal", routeSubtitle: "Musée, marché et berges en une traversée lisible.",
                transportTitle: "Métro, bus et taxi", transportDetail: "Le réseau couvre largement la ville ; vérifiez les travaux et le dernier départ le jour même.",
                stationTitle: "Gare de Lyon", stationDetail: "Place Louis-Armand, 12e arrondissement.", station: .init(latitude: 48.8443, longitude: 2.3739)
            ),
            profile(
                3, "Kinshasa", "RDC", "Énergie, musique et fleuve immense.",
                "Kinshasa demande de comprendre les distances et les heures de circulation. Gombe, Kintambo et Ngaliema offrent des lectures très différentes de la ville.",
                .emerald, -4.325, 15.3222, "27° · Couvert", "Africa/Kinshasa",
                neighborhoods: [("Gombe", "Institutions, restaurants et promenades proches du fleuve.", "building.columns"), ("Kintambo", "Un secteur vivant entre ateliers, marché et grands axes.", "music.note"), ("Ngaliema", "Culture, relief et quartiers étendus vers l’ouest.", "leaf")],
                places: [
                    place("Musée national de la RDC", .museum, "Un point d’entrée pour les arts et les histoires du pays.", "Boulevard Triomphal", "Lingwala", -4.325, 15.307, .gold),
                    place("Académie des Beaux-Arts", .museum, "Expositions et ateliers liés à la création congolaise.", "Avenue de la Libération", "Gombe", -4.323, 15.3, .blue),
                    place("Marché des Valeurs", .market, "Artisanat et objets à regarder avec le temps de discuter.", "Avenue des Valeurs", "Gombe", -4.307, 15.29, .coral),
                    place("Promenade du fleuve", .landmark, "Le fleuve donne son échelle à la ville et change la lumière.", "Rive du Congo", "Gombe", -4.301, 15.312, .emerald),
                ],
                tips: ["Prévoyez une marge importante entre deux rendez-vous.", "Organisez vos déplacements par zone plutôt que par liste de lieux."],
                routeTitle: "Kinshasa, arts et fleuve", routeSubtitle: "Une sélection courte à organiser avec un transport local fiable.",
                transportTitle: "Taxi et transport organisé", transportDetail: "Convenez du prix et du point de rendez-vous avant le départ ; les temps de trajet varient fortement.",
                stationTitle: "Gare centrale de Kinshasa", stationDetail: "Secteur de la Gombe, accès à confirmer avant le déplacement.", station: .init(latitude: -4.3017, longitude: 15.315)
            ),
            profile(
                4, "Lisbonne", "Portugal", "Collines, azulejos et lumière de l’Atlantique.",
                "Lisbonne se découvre lentement, de miradouro en miradouro, en alternant les collines anciennes et les quartiers tournés vers le Tage.",
                .gold, 38.7223, -9.1393, "23° · Ensoleillé", "Europe/Lisbon",
                neighborhoods: [("Alfama", "Ruelles pentues, vues et traces de la ville ancienne.", "stairs"), ("Baixa et Chiado", "Places, commerces et connexions faciles.", "building.2"), ("Príncipe Real", "Jardins, design et adresses contemporaines.", "leaf")],
                places: [
                    place("Castelo de São Jorge", .landmark, "Un repère haut pour lire la ville et le Tage.", "Rua de Santa Cruz", "Alfama", 38.7139, -9.1335, .gold),
                    place("MAAT", .museum, "Architecture contemporaine et expositions au bord du fleuve.", "Avenida Brasília", "Belém", 38.6959, -9.1947, .blue),
                    place("Jardim da Estrela", .garden, "Une pause ombragée loin des axes les plus fréquentés.", "Praça da Estrela", "Estrela", 38.7147, -9.1591, .emerald),
                    place("Mercado da Ribeira", .market, "Un marché historique devenu grande halte gourmande.", "Avenida 24 de Julho", "Cais do Sodré", 38.7068, -9.1456, .coral),
                ],
                tips: ["Gardez de bonnes chaussures pour les pavés et les pentes.", "Regroupez Alfama et Baixa, puis gardez Belém pour une autre demi-journée."],
                routeTitle: "Lisbonne entre collines et Tage", routeSubtitle: "Des hauteurs anciennes jusqu’aux quais.",
                transportTitle: "Métro, tram et funiculaire", transportDetail: "Combinez marche et réseau public ; les lignes historiques peuvent être très chargées.",
                stationTitle: "Gare do Rossio", stationDetail: "Centre-ville, près de la Praça dos Restauradores.", station: .init(latitude: 38.7141, longitude: -9.1415)
            ),
            profile(
                5, "Tokyo", "Japon", "Des mondes entiers à chaque station.",
                "Tokyo se comprend par lignes et quartiers. Choisissez deux zones proches par jour plutôt que de traverser constamment l’agglomération.",
                .violet, 35.6762, 139.6503, "25° · Nuageux", "Asia/Tokyo",
                neighborhoods: [("Asakusa", "Temples, rues commerçantes et Tokyo populaire.", "torii"), ("Shibuya", "Mode, culture urbaine et flux continus.", "figure.walk.motion"), ("Yanaka", "Ruelles calmes, petits temples et échelle de quartier.", "house")],
                places: [
                    place("Sensō-ji", .landmark, "Un grand temple à découvrir tôt avant l’affluence.", "Asakusa", "Taitō", 35.7148, 139.7967, .terracotta),
                    place("Meiji-jingū", .landmark, "Une transition boisée spectaculaire près de Harajuku.", "Yoyogi", "Shibuya", 35.6764, 139.6993, .emerald),
                    place("Parc d’Ueno", .garden, "Musées, étang et espace pour ralentir.", "Uenokōen", "Taitō", 35.7146, 139.7732, .emerald),
                    place("Carrefour de Shibuya", .landmark, "Un repère urbain à observer autant qu’à traverser.", "Shibuya", "Shibuya", 35.6595, 139.7005, .violet),
                ],
                tips: ["Choisissez vos journées par ligne de train et par quartier.", "Évitez les heures de pointe avec des bagages volumineux."],
                routeTitle: "Tokyo traditionnel, d’Ueno à Asakusa", routeSubtitle: "Parc, rues anciennes et grand temple.",
                transportTitle: "Train et métro", transportDetail: "Une carte de transport rechargeable simplifie les correspondances ; vérifiez le dernier train.",
                stationTitle: "Gare de Tokyo", stationDetail: "Marunouchi, Chiyoda.", station: .init(latitude: 35.6812, longitude: 139.7671)
            ),
            profile(
                6, "Dakar", "Sénégal", "Océan, art et conversations sans fin.",
                "Dakar se vit entre Plateau, quartiers côtiers et scènes créatives. Les distances paraissent courtes mais la circulation impose son rythme.",
                .coral, 14.7167, -17.4677, "26° · Vent", "Africa/Dakar",
                neighborhoods: [("Plateau", "Institutions, musées, marchés et architecture du centre.", "building.columns"), ("Les Almadies", "Océan, restaurants et fins de journée.", "water.waves"), ("Médina", "Vie de quartier, musique et marchés.", "music.note")],
                places: [
                    place("Musée des Civilisations noires", .museum, "Une entrée majeure dans les histoires culturelles du continent.", "Place de la Gare", "Plateau", 14.6754, -17.432, .gold),
                    place("Monument de la Renaissance africaine", .landmark, "Un repère monumental avec une vue large sur la presqu’île.", "Ouakam", "Ouakam", 14.7221, -17.4948, .terracotta),
                    place("Marché Kermel", .market, "Une halle historique au cœur du Plateau.", "Rue de la République", "Plateau", 14.6687, -17.4337, .coral),
                    place("Plage de Ngor", .garden, "Une halte océanique à organiser selon la météo et l’affluence.", "Ngor", "Ngor", 14.7465, -17.515, .blue),
                ],
                tips: ["Prévoyez vos traversées avant les heures de forte circulation.", "Gardez une soirée pour la musique et vérifiez le programme le jour même."],
                routeTitle: "Dakar, du Plateau à l’océan", routeSubtitle: "Culture, marché et grands repères de la presqu’île.",
                transportTitle: "Taxi et transport collectif", transportDetail: "Confirmez le prix ou le mode de paiement avant le départ et gardez une marge de trajet.",
                stationTitle: "Gare de Dakar", stationDetail: "Place de la Gare, dans le Plateau.", station: .init(latitude: 14.6751, longitude: -17.4322)
            ),
            profile(
                7, "Londres", "Royaume-Uni", "Créative, multiple et toujours en mouvement.",
                "Londres fonctionne comme un archipel de quartiers. Reliez une zone centrale à un marché ou une promenade au bord de la Tamise.",
                .blue, 51.5072, -0.1276, "16° · Nuageux", "Europe/London",
                neighborhoods: [("Soho", "Théâtres, restaurants et rues animées jusque tard.", "theatermasks"), ("Shoreditch", "Création, marchés et vie nocturne à l’est.", "paintpalette"), ("South Bank", "Culture et promenade continue le long de la Tamise.", "water.waves")],
                places: [
                    place("Tate Modern", .museum, "Art moderne dans une ancienne centrale au bord du fleuve.", "Bankside", "South Bank", 51.5076, -0.0994, .blue),
                    place("Borough Market", .market, "Un marché alimentaire très fréquenté : venez hors du pic du déjeuner.", "Southwark Street", "Southwark", 51.5055, -0.091, .coral),
                    place("Hyde Park", .garden, "Une grande respiration entre plusieurs quartiers centraux.", "Hyde Park", "Westminster", 51.5073, -0.1657, .emerald),
                    place("Tower Bridge", .landmark, "Un repère sur la Tamise à intégrer dans une marche plus large.", "Tower Bridge Road", "Tower Hamlets", 51.5055, -0.0754, .gold),
                ],
                tips: ["Regroupez vos visites par secteur de métro.", "Le paiement sans contact simplifie la plupart des trajets urbains."],
                routeTitle: "Londres le long de la Tamise", routeSubtitle: "Marché, art moderne et grands repères fluviaux.",
                transportTitle: "Tube, bus et train urbain", transportDetail: "Utilisez le sans-contact et vérifiez les fermetures de ligne avant les longs déplacements.",
                stationTitle: "London Waterloo", stationDetail: "Waterloo Road, South Bank.", station: .init(latitude: 51.5036, longitude: -0.1143)
            ),
            profile(
                8, "New York", "États-Unis", "Des horizons verticaux et mille vies de quartier.",
                "New York gagne à être parcourue bloc après bloc. Choisissez un secteur de Manhattan ou de Brooklyn et laissez la rue construire la journée.",
                .emerald, 40.7128, -74.006, "22° · Éclaircies", "America/New_York",
                neighborhoods: [("Lower Manhattan", "Histoire, grands axes et vues sur le port.", "building.2"), ("Lower East Side", "Petites adresses, culture et soirées.", "music.note"), ("Brooklyn Heights", "Rues calmes et promenade face à Manhattan.", "water.waves")],
                places: [
                    place("Metropolitan Museum of Art", .museum, "Des collections immenses : ciblez quelques salles.", "Fifth Avenue", "Upper East Side", 40.7794, -73.9632, .gold),
                    place("High Line", .garden, "Une promenade suspendue pour relier art, architecture et Hudson.", "Gansevoort Street", "Chelsea", 40.748, -74.0048, .emerald),
                    place("Grand Central Terminal", .landmark, "Une gare monumentale qui reste un vrai lieu de passage.", "East 42nd Street", "Midtown", 40.7527, -73.9772, .blue),
                    place("Brooklyn Bridge", .landmark, "Traversez tôt pour profiter de l’espace et des vues.", "Brooklyn Bridge", "Civic Center", 40.7061, -73.9969, .violet),
                ],
                tips: ["Ne programmez pas Manhattan et Brooklyn comme un seul quartier.", "Marchez les courtes distances : la rue fait partie de la visite."],
                routeTitle: "New York, du pont aux quartiers bas", routeSubtitle: "Une traversée urbaine entre vues, rues et grands repères.",
                transportTitle: "Subway, bus et taxi", transportDetail: "Le métro reste le repère principal ; consultez les changements de service le jour même.",
                stationTitle: "Grand Central Terminal", stationDetail: "89 East 42nd Street, Midtown.", station: .init(latitude: 40.7527, longitude: -73.9772)
            ),
            profile(
                9, "Barcelone", "Espagne", "Mer, design et longues fins de journée.",
                "Barcelone relie quartiers intimes, architecture audacieuse et rythme méditerranéen. Gardez la mer et l’Eixample comme deux repères simples.",
                .coral, 41.3874, 2.1686, "24° · Ensoleillé", "Europe/Madrid",
                neighborhoods: [("Eixample", "Architecture moderniste et grandes avenues lisibles.", "square.grid.3x3"), ("Gràcia", "Places de quartier et rythme plus local.", "cup.and.saucer"), ("El Born", "Ruelles, culture et proximité du parc.", "building.2")],
                places: [
                    place("Sagrada Família", .landmark, "Une architecture à voir dehors et dedans sur réservation.", "Carrer de Mallorca", "Eixample", 41.4036, 2.1744, .gold),
                    place("Museu Picasso", .museum, "Un parcours dense dans plusieurs palais du Born.", "Carrer de Montcada", "El Born", 41.3853, 2.1809, .blue),
                    place("Mercat de Santa Caterina", .market, "Un marché central avec une couverture devenue repère urbain.", "Avinguda de Francesc Cambó", "Ciutat Vella", 41.3865, 2.177, .coral),
                    place("Park Güell", .garden, "Architecture, relief et vues : réservez la zone monumentale.", "Carrer d’Olot", "Gràcia", 41.4145, 2.1527, .emerald),
                ],
                tips: ["Réservez les grands sites de Gaudí avant le séjour.", "Gardez un quartier de bord de mer pour la fin de journée."],
                routeTitle: "Barcelone moderniste et quotidienne", routeSubtitle: "Architecture majeure, marché et places de quartier.",
                transportTitle: "Métro, bus et taxi", transportDetail: "Le réseau est simple pour relier les quartiers ; marchez à l’intérieur de chaque zone.",
                stationTitle: "Barcelona Sants", stationDetail: "Plaça dels Països Catalans.", station: .init(latitude: 41.3791, longitude: 2.14)
            ),
            profile(
                10, "Rome", "Italie", "La ville éternelle, vécue au présent.",
                "Rome se révèle entre monuments, places de quartier et pauses à l’ombre. Avancez par zones pour éviter de transformer la journée en transfert.",
                .gold, 41.9028, 12.4964, "26° · Ensoleillé", "Europe/Rome",
                neighborhoods: [("Centro Storico", "Places, églises et rues très fréquentées.", "building.columns"), ("Trastevere", "Ruelles, restaurants et vie du soir.", "moon.stars"), ("Monti", "Petites places et accès facile aux grands sites antiques.", "building.2")],
                places: [
                    place("Colisée", .landmark, "Réservez un créneau et reliez la visite au Forum.", "Piazza del Colosseo", "Monti", 41.8902, 12.4922, .terracotta),
                    place("Galleria Borghese", .museum, "Une collection concentrée dans un parc immense.", "Piazzale Scipione Borghese", "Pinciano", 41.9142, 12.4922, .blue),
                    place("Campo de’ Fiori", .market, "Une place de marché le matin, très différente le soir.", "Campo de’ Fiori", "Regola", 41.8957, 12.4722, .coral),
                    place("Villa Borghese", .garden, "Une grande pause verte au-dessus du centre historique.", "Villa Borghese", "Pinciano", 41.9128, 12.4852, .emerald),
                ],
                tips: ["Regroupez les sites antiques et gardez le centre baroque pour une autre marche.", "Prévoyez de l’eau et des pauses à l’ombre en été."],
                routeTitle: "Rome, de l’Antiquité aux places", routeSubtitle: "Grands repères, petites rues et respiration dans les jardins.",
                transportTitle: "Métro, tram, bus et taxi", transportDetail: "Marchez dans le centre et utilisez le réseau pour relier les zones plus éloignées.",
                stationTitle: "Roma Termini", stationDetail: "Piazza dei Cinquecento.", station: .init(latitude: 41.901, longitude: 12.5018)
            ),
        ]
    }

    private static func profile(
        _ index: Int, _ name: String, _ country: String, _ tagline: String, _ overview: String,
        _ artwork: ArtworkStyle, _ latitude: Double, _ longitude: Double, _ weather: String, _ timeZone: String,
        neighborhoods: [(String, String, String)], places: [PlaceSeed], tips: [String],
        routeTitle: String, routeSubtitle: String, transportTitle: String, transportDetail: String,
        stationTitle: String, stationDetail: String, station: Coordinate
    ) -> CityProfile {
        CityProfile(
            city: City(
                id: cityID(index), slug: slug(for: name), name: name, country: country, tagline: tagline, overview: overview,
                artwork: artwork, coordinate: .init(latitude: latitude, longitude: longitude),
                weatherPlaceholder: weather, timeZoneIdentifier: timeZone, metadata: .editorial
            ),
            neighborhoods: neighborhoods.map { .init(name: $0.0, summary: $0.1, symbol: $0.2) },
            places: places,
            tips: tips,
            routeTitle: routeTitle,
            routeSubtitle: routeSubtitle,
            transportTitle: transportTitle,
            transportDetail: transportDetail,
            stationTitle: stationTitle,
            stationDetail: stationDetail,
            stationCoordinate: station
        )
    }

    private static func place(
        _ name: String, _ category: Place.Category, _ summary: String, _ address: String,
        _ neighborhood: String, _ latitude: Double, _ longitude: Double, _ artwork: ArtworkStyle
    ) -> PlaceSeed {
        PlaceSeed(
            name: name, category: category, summary: summary, address: address,
            neighborhood: neighborhood, coordinate: .init(latitude: latitude, longitude: longitude), artwork: artwork
        )
    }

    private static func cityID(_ index: Int) -> UUID { stableID("10000000", index) }

    private static func slug(for name: String) -> String {
        name
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "fr"))
            .lowercased()
            .split { !$0.isLetter && !$0.isNumber }
            .joined(separator: "-")
    }

    private static func stableID(_ namespace: String, _ value: Int) -> UUID {
        UUID(uuidString: "\(namespace)-0000-0000-0000-\(String(format: "%012d", value))")!
    }
}

private struct CityProfile {
    let city: City
    let neighborhoods: [NeighborhoodSeed]
    let places: [PlaceSeed]
    let tips: [String]
    let routeTitle: String
    let routeSubtitle: String
    let transportTitle: String
    let transportDetail: String
    let stationTitle: String
    let stationDetail: String
    let stationCoordinate: Coordinate
}

private struct NeighborhoodSeed {
    let name: String
    let summary: String
    let symbol: String
}

private struct PlaceSeed {
    let name: String
    let category: Place.Category
    let summary: String
    let address: String
    let neighborhood: String
    let coordinate: Coordinate
    let artwork: ArtworkStyle
}
