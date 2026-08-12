import SwiftUI

struct CityStoryHero: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var currentID: UUID?
    let city: City
    let cards: [CityStoryCard]

    private var currentIndex: Int {
        guard let currentID, let index = cards.firstIndex(where: { $0.id == currentID }) else { return 0 }
        return index
    }

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(cards) { card in
                        CityStorySlide(
                            city: city,
                            card: card,
                            reduceMotion: reduceMotion
                        )
                        .containerRelativeFrame(.horizontal)
                        .id(card.id)
                        .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                            content
                                .opacity(phase.isIdentity ? 1 : 0.86)
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.paging)
            .defaultScrollAnchor(.leading)
            .scrollPosition(id: $currentID, anchor: .center)

            StoryProgress(count: cards.count, currentIndex: currentIndex)
                .padding(.horizontal, Theme.Spacing.large)
                .padding(.top, 124)
                .allowsHitTesting(false)
        }
        .frame(height: 540)
        .background(Color.black)
        .clipped()
        .onAppear { currentID = cards.first?.id }
        .onChange(of: cards.map(\.id)) { _, ids in
            if currentID == nil || !ids.contains(currentID!) { currentID = ids.first }
        }
        .onChange(of: currentID) { oldValue, newValue in
            guard oldValue != nil, newValue != oldValue else { return }
            UISelectionFeedbackGenerator().selectionChanged()
        }
        .task(id: currentID) {
            guard !reduceMotion, cards.count > 1, currentID != nil else { return }
            do {
                try await Task.sleep(for: .seconds(6))
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            let nextIndex = (currentIndex + 1) % cards.count
            withAnimation(.smooth(duration: 0.65)) {
                currentID = cards[nextIndex].id
            }
        }
        .task(id: cards.map(\.imageURL)) {
            await StoryImagePreloader.preload(cards.compactMap(\.imageURL))
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Introduction à \(city.name), carte \(currentIndex + 1) sur \(cards.count)")
    }
}

private struct CityStorySlide: View {
    let city: City
    let card: CityStoryCard
    let reduceMotion: Bool

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                StoryImage(url: card.imageURL, fallbackURL: city.heroImageURL, fallback: city.artwork)
                    .frame(width: geometry.size.width + (reduceMotion ? 0 : 36), height: geometry.size.height)
                    .offset(x: reduceMotion ? 0 : geometry.frame(in: .global).minX * -0.08)

                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.08), location: 0),
                        .init(color: .clear, location: 0.30),
                        .init(color: .black.opacity(0.28), location: 0.52),
                        .init(color: .black.opacity(0.92), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                storyContent
                    .frame(width: max(0, geometry.size.width - (Theme.Spacing.large * 2)), alignment: .leading)
                    .padding(.horizontal, Theme.Spacing.large)
                    .padding(.bottom, Theme.Spacing.large)
                    .frame(width: geometry.size.width, alignment: .leading)
                    .frame(maxHeight: .infinity, alignment: .bottomLeading)

                if let credit = card.imageCredit {
                    ImageCreditLabel(credit: credit)
                        .padding(.trailing, Theme.Spacing.medium)
                        .padding(.top, 146)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
        }
    }

    private var storyContent: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.small) {
            Text(card.eyebrow)
                .font(.caption.bold())
                .tracking(1.7)

            Text(card.title)
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .tracking(-0.7)
                .lineLimit(3)
                .minimumScaleFactor(0.72)

            Text(card.body)
                .font(.body)
                .lineSpacing(3)
                .lineLimit(4)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.white)
        .scrollTransition(.interactive, axis: .horizontal) { content, phase in
            content
                .opacity(phase.isIdentity ? 1 : 0.48)
        }
    }

}

private struct ImageCreditLabel: View {
    let credit: ImageCredit

    var body: some View {
        Group {
            if let sourceURL = credit.sourceURL {
                Link(destination: sourceURL) { label }
            } else {
                label
            }
        }
        .accessibilityLabel("Photo par \(credit.author), licence \(credit.license)")
    }

    private var label: some View {
        Text("© \(credit.author) · \(credit.license)")
            .font(.system(size: 9, weight: .medium))
            .lineLimit(1)
            .foregroundStyle(.white.opacity(0.78))
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(.black.opacity(0.42), in: .capsule)
    }
}

private struct StoryProgress: View {
    let count: Int
    let currentIndex: Int

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(.white.opacity(index == currentIndex ? 0.96 : 0.34))
                    .frame(height: 3)
                    .animation(Theme.Motion.quick, value: currentIndex)
            }
        }
        .padding(4)
        .background(.black.opacity(0.18), in: .capsule)
        .accessibilityHidden(true)
    }
}

private struct StoryImage: View {
    let url: URL?
    let fallbackURL: URL?
    let fallback: ArtworkStyle

    var body: some View {
        ZStack {
            DestinationArtwork(style: fallback, height: 540, remoteImageURL: fallbackURL)
            if let url {
                AsyncImage(url: url, transaction: .init(animation: .easeOut(duration: 0.25))) { phase in
                    if case .success(let image) = phase {
                        image.resizable().scaledToFill().transition(.opacity)
                    }
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

private enum StoryImagePreloader {
    static func preload(_ urls: [URL]) async {
        await withTaskGroup(of: Void.self) { group in
            for url in urls.dropFirst().prefix(4) {
                group.addTask {
                    var request = URLRequest(url: url)
                    request.cachePolicy = .returnCacheDataElseLoad
                    _ = try? await URLSession.shared.data(for: request)
                }
            }
        }
    }
}

#Preview {
    CityStoryHero(city: MockData.cities[0], cards: MockCityStories.marrakechCards)
        .ignoresSafeArea()
}
