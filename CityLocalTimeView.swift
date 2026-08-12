import SwiftUI

struct CityLocalTimeView: View {
    let city: City
    var compact = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            Group {
                if compact {
                    VStack(alignment: .leading, spacing: 3) {
                        Label("Heure locale", systemImage: "clock")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.Colors.textSecondary)
                        HStack(spacing: 5) {
                            Text(localTime(at: context.date))
                                .font(.headline.monospacedDigit())
                            Text(timeDifference(at: context.date))
                                .font(.caption)
                                .foregroundStyle(Theme.Colors.textSecondary)
                        }
                    }
                } else {
                    HStack(spacing: 7) {
                        Image(systemName: "clock")
                            .foregroundStyle(Theme.Colors.accent)
                        Text(localTime(at: context.date))
                            .font(.headline.monospacedDigit())
                        Text("·")
                            .foregroundStyle(Theme.Colors.textTertiary)
                        Text(timeDifference(at: context.date))
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                    .font(.subheadline)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Heure locale à \(city.name), \(localTime(at: context.date)), \(timeDifference(at: context.date)) par rapport à vous")
        }
    }

    private func localTime(at date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.autoupdatingCurrent
        formatter.timeZone = city.timeZone
        formatter.setLocalizedDateFormatFromTemplate("HHmm")
        return formatter.string(from: date)
    }

    private func timeDifference(at date: Date) -> String {
        let seconds = city.timeZone.secondsFromGMT(for: date) - TimeZone.autoupdatingCurrent.secondsFromGMT(for: date)
        let minutes = seconds / 60
        guard minutes != 0 else { return "même heure" }

        let sign = minutes > 0 ? "+" : "−"
        let absoluteMinutes = abs(minutes)
        let hours = absoluteMinutes / 60
        let remainingMinutes = absoluteMinutes % 60
        if remainingMinutes == 0 { return "\(sign)\(hours) h" }
        return "\(sign)\(hours) h \(remainingMinutes)"
    }
}
