import SwiftUI

struct CityCard: View {
    let city: City

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DestinationArtwork(style: city.artwork, height: 210, remoteImageURL: city.heroImageURL)
                .overlay(alignment: .topLeading) {
                    Text("\(city.name.uppercased()) — STREET NOTES")
                        .font(.caption2.monospaced().weight(.semibold))
                        .tracking(1.2)
                        .foregroundStyle(.white.opacity(0.88))
                        .padding(Theme.Spacing.medium)
                }

            VStack(alignment: .leading, spacing: Theme.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    Text(city.name)
                        .font(.title2.bold())
                        .fontWidth(.condensed)
                    Spacer()
                    Text(city.country.uppercased())
                        .font(.caption.monospaced().weight(.semibold))
                        .foregroundStyle(Theme.Colors.accent)
                }
                Text(city.tagline)
                    .font(.subheadline)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .lineLimit(2)
            }
            .padding(Theme.Spacing.medium)
        }
        .cardSurface(radius: Theme.Radius.large)
        .clipShape(.rect(cornerRadius: Theme.Radius.large))
        .contentShape(.rect)
    }
}

struct CategoryCard: View {
    let category: CityCategory

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            Image(systemName: category.kind.symbol)
                .font(.title2)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Theme.Colors.accent)
            Text(category.kind.title)
                .font(.headline)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
            Text(category.intro)
                .font(.caption)
                .foregroundStyle(Theme.Colors.textSecondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, minHeight: 130, alignment: .topLeading)
        .padding(Theme.Spacing.medium)
        .cardSurface()
        .contentShape(.rect)
    }
}

struct PlaceCard: View {
    let place: Place

    var body: some View {
        HStack(spacing: Theme.Spacing.medium) {
            DestinationArtwork(style: place.artwork, height: 104)
                .frame(width: 104)
                .clipShape(.rect(cornerRadius: Theme.Radius.medium))
            VStack(alignment: .leading, spacing: 5) {
                Text(place.category.title.uppercased())
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.Colors.accent)
                Text(place.name).font(.headline)
                Text(place.summary).font(.subheadline).foregroundStyle(Theme.Colors.textSecondary).lineLimit(2)
                Label(place.neighborhood, systemImage: "mappin")
                    .font(.caption).foregroundStyle(Theme.Colors.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .contentShape(.rect)
    }
}

struct RouteCard: View {
    let route: WalkingRoute

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            HStack(alignment: .top) {
                Image(systemName: "point.bottomleft.forward.to.point.topright.scurvepath")
                    .font(.title2)
                    .foregroundStyle(Theme.Colors.accent)
                Spacer()
                Text("\(route.stops.count) étapes")
                    .font(.caption.weight(.semibold)).foregroundStyle(Theme.Colors.textSecondary)
            }
            Text(route.title).font(.title3.bold())
            Text(route.subtitle).font(.subheadline).foregroundStyle(Theme.Colors.textSecondary).lineLimit(2)
            HStack(spacing: Theme.Spacing.medium) {
                Label(route.durationText, systemImage: "clock")
                Label(route.distanceText, systemImage: "figure.walk")
            }
            .font(.caption.weight(.medium))
        }
        .padding(Theme.Spacing.large)
        .cardSurface(radius: Theme.Radius.large)
        .contentShape(.rect)
    }
}

extension WalkingRoute {
    var durationText: String {
        let hours = durationMinutes / 60
        let minutes = durationMinutes % 60
        return hours > 0 ? "\(hours) h \(minutes > 0 ? "\(minutes)" : "")" : "\(minutes) min"
    }
    var distanceText: String { distanceKilometers.formatted(.number.precision(.fractionLength(1))) + " km" }
}
