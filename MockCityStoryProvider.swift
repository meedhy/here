import Foundation

struct MockCityStoryProvider: CityStoryProvider {
    func storyCards(for city: City, context: RecommendationContext) async throws -> [CityStoryCard] {
        MockCityStories.cards(for: city)
    }
}
