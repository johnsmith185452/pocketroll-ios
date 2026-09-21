import SwiftUI

struct AppRootView: View {
    var body: some View {
        ZStack {
            PocketTheme.graphite
                .ignoresSafeArea()
            CameraScreen()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)) { _ in
            Task { await FilmEngine.shared.clearCaches() }
        }
    }
}
