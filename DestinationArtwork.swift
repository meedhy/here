import SwiftUI

struct DestinationArtwork: View {
    let style: ArtworkStyle
    var height: CGFloat = 260
    var remoteImageURL: URL? = nil

    private var colors: [Color] {
        switch style {
        case .terracotta: [.orange.opacity(0.95), .red.opacity(0.75), .brown]
        case .blue: [.blue.opacity(0.85), .cyan.opacity(0.5), .indigo]
        case .emerald: [.green.opacity(0.8), .teal, .black.opacity(0.7)]
        case .violet: [.indigo, .purple.opacity(0.85), .pink.opacity(0.6)]
        case .coral: [.orange, .pink.opacity(0.75), .blue.opacity(0.65)]
        case .gold: [.yellow.opacity(0.9), .orange.opacity(0.8), .blue.opacity(0.55)]
        }
    }

    private var fallbackImageURL: URL? {
        let value: String = switch style {
        case .terracotta: "https://images.unsplash.com/photo-1597212618440-806262de4f6b?auto=format&fit=crop&w=1400&q=85"
        case .blue: "https://images.unsplash.com/photo-1502602898657-3e91760cbb34?auto=format&fit=crop&w=1400&q=85"
        case .emerald: "https://images.unsplash.com/photo-1516026672322-bc52d61a55d5?auto=format&fit=crop&w=1400&q=85"
        case .violet: "https://images.unsplash.com/photo-1540959733332-eab4deabeeaf?auto=format&fit=crop&w=1400&q=85"
        case .coral: "https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1400&q=85"
        case .gold: "https://images.unsplash.com/photo-1555881400-74d7acaacd8b?auto=format&fit=crop&w=1400&q=85"
        }
        return URL(string: value)
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            AsyncImage(url: remoteImageURL ?? fallbackImageURL) { phase in
                if case .success(let image) = phase {
                    image.resizable().scaledToFill()
                }
            }
            LinearGradient(colors: [.clear, .black.opacity(0.42)], startPoint: .center, endPoint: .bottom)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
        .accessibilityHidden(true)
    }
}
