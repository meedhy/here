import SwiftUI

struct CityMarkerView: View {
    let city: City
    let state: CityState
    @State private var pulse = false

    private var isLocated: Bool { state.contains(.located) }
    private var isHighlighted: Bool {
        isLocated || state.contains(.visited) || state.contains(.selected)
    }

    var body: some View {
        VStack(spacing: 5) {
            ZStack(alignment: .topTrailing) {
                if state.contains(.visited) || isLocated {
                    Circle()
                        .stroke(markerColor.opacity(pulse ? 0.08 : 0.42), lineWidth: 2)
                        .frame(width: 34, height: 34)
                        .scaleEffect(pulse ? 1.55 : 1)
                }

                Circle()
                    .fill(markerColor)
                    .frame(width: 28, height: 28)
                    .overlay {
                        Image(systemName: markerSymbol)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .overlay { Circle().stroke(.white.opacity(0.9), lineWidth: 2) }

            }
            .frame(width: 34, height: 34)

            if state.contains(.selected) || isLocated {
                Text(city.name)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.68), in: .capsule)
                    .overlay { Capsule().stroke(.white.opacity(0.14), lineWidth: 0.75) }
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .shadow(color: .black.opacity(isHighlighted ? 0.34 : 0.2), radius: 7, y: 3)
        .contentShape(.rect)
        .scaleEffect(state.contains(.selected) ? 1.08 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(city.name), \(accessibilityStatus)")
        .accessibilityHint("Affiche les quartiers et les adresses choisies")
        .animation(Theme.Motion.quick, value: state)
        .onAppear {
            guard isLocated else { return }
            withAnimation(.easeInOut(duration: 1.25).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .onChange(of: isLocated) { _, isLocated in
            guard isLocated else {
                pulse = false
                return
            }
            withAnimation(.easeInOut(duration: 1.25).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .onChange(of: state.contains(.visited)) { wasVisited, isVisited in
            guard !wasVisited, isVisited else { return }
            pulse = false
            withAnimation(.easeOut(duration: 0.75)) { pulse = true }
        }
    }

    private var markerColor: Color {
        if isLocated { return Theme.Colors.location }
        if state.contains(.visited) { return Color.green }
        return Color.orange
    }

    private var markerSymbol: String {
        if isLocated { return "location.fill" }
        if state.contains(.visited) { return "checkmark" }
        return "sparkles"
    }

    private var accessibilityStatus: String {
        if isLocated { return "autour de vous" }
        if state.contains(.visited) { return "déjà visitée" }
        return "à explorer"
    }
}

#Preview {
    ZStack {
        Color.black
        CityMarkerView(
            city: MockData.cities[0],
            state: [.available, .visited, .selected]
        )
    }
}
