import SwiftUI

@MainActor
@Observable
final class CityIntentCustomization {
    private struct Snapshot: Codable {
        let order: [CityCategory.Kind]
        let favorites: [CityCategory.Kind]
    }

    private(set) var order: [CityCategory.Kind] = []
    private(set) var favorites: Set<CityCategory.Kind> = []
    private let storageKey: String
    private let defaults: UserDefaults

    init(cityID: UUID, defaults: UserDefaults = .standard) {
        storageKey = "city-intent-customization.\(cityID.uuidString)"
        self.defaults = defaults
        guard
            let data = defaults.data(forKey: storageKey),
            let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data)
        else { return }

        order = snapshot.order
        favorites = Set(snapshot.favorites)
    }

    func ordered(_ categories: [CityCategory]) -> [CityCategory] {
        let categoriesByKind = Dictionary(uniqueKeysWithValues: categories.map { ($0.kind, $0) })
        let savedCategories = order.compactMap { categoriesByKind[$0] }
        let savedKinds = Set(savedCategories.map(\.kind))
        return savedCategories + categories.filter { !savedKinds.contains($0.kind) }
    }

    func isFavorite(_ category: CityCategory) -> Bool {
        favorites.contains(category.kind)
    }

    func toggleFavorite(_ category: CityCategory) {
        if favorites.contains(category.kind) {
            favorites.remove(category.kind)
        } else {
            favorites.insert(category.kind)
        }
        persist()
    }

    func move(_ categories: [CityCategory], from source: IndexSet, to destination: Int) {
        var updatedOrder = ordered(categories).map(\.kind)
        updatedOrder.move(fromOffsets: source, toOffset: destination)
        order = updatedOrder
        persist()
    }

    func reset() {
        order = []
        favorites = []
        defaults.removeObject(forKey: storageKey)
    }

    private func persist() {
        let snapshot = Snapshot(order: order, favorites: Array(favorites))
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: storageKey)
    }
}

struct CityIntentHub: View {
    @State private var customization: CityIntentCustomization
    let city: City
    let categories: [CityCategory]

    init(city: City, categories: [CityCategory]) {
        self.city = city
        self.categories = categories
        _customization = State(initialValue: CityIntentCustomization(cityID: city.id))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            hubHeader

            VStack(spacing: 0) {
                ForEach(visibleCategories) { category in
                    CityIntentLine(
                        category: category,
                        destination: { destination(for: category) }
                    )

                    if category.id != visibleCategories.last?.id {
                        Divider()
                            .padding(.leading, 68)
                    }
                }
            }
            .cardSurface(radius: Theme.Radius.large)
        }
    }

    private var hubHeader: some View {
        Text("Explorer")
            .font(.title2.bold())
            .fontWidth(.condensed)
    }

    private var visibleCategories: [CityCategory] {
        customization.ordered(categories).filter { $0.kind != .essentials }
    }

    @ViewBuilder
    private func destination(for category: CityCategory) -> some View {
        if category.kind == .essentials {
            EssentialsView(city: city)
        } else {
            CategoryDetailView(city: city, category: category)
        }
    }

}

private struct CityIntentLine<Destination: View>: View {
    let category: CityCategory
    @ViewBuilder let destination: () -> Destination

    var body: some View {
        NavigationLink(destination: destination) {
            HStack(spacing: Theme.Spacing.medium) {
                Image(systemName: category.kind.symbol)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.Colors.accent)
                    .symbolRenderingMode(.hierarchical)
                    .frame(width: 40, height: 40)
                    .background(Theme.Colors.surfaceMuted, in: .rect(cornerRadius: Theme.Radius.small))

                Text(category.kind.title)
                    .font(.headline)

                Spacer(minLength: Theme.Spacing.small)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
            .padding(.horizontal, Theme.Spacing.medium)
            .padding(.vertical, 12)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            CityIntentHub(city: MockData.cities[0], categories: MockData.guides[0].categories)
                .padding()
        }
        .background(Theme.Colors.canvas)
    }
}
