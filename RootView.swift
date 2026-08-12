import SwiftUI

struct RootView: View {
    let startupWarning: String?
    @State private var isShowingStartupWarning: Bool

    init(startupWarning: String? = nil) {
        self.startupWarning = startupWarning
        _isShowingStartupWarning = State(initialValue: startupWarning != nil)
    }

    var body: some View {
        NavigationStack {
            WorldView()
        }
        .alert("Stockage temporaire", isPresented: $isShowingStartupWarning) {
            Button("Continuer", role: .cancel) {}
        } message: {
            if let startupWarning { Text(startupWarning) }
        }
    }
}

#Preview {
    RootView()
        .environment(AppState.preview)
        .environment(VisitedCitiesRepository.preview)
        .environment(UserLocationManager.preview)
}
