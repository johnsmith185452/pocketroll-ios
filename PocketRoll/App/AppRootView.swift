import SwiftUI

struct AppRootView: View {
    @State private var session: AppSession?
    @State private var errorMessage: String?
    @State private var attempt = 0

    var body: some View {
        ZStack {
            PocketTheme.graphite
                .ignoresSafeArea()
            if let session {
                CameraScreen(model: session.camera, library: session.library, preferences: session.preferences)
            } else if let errorMessage {
                CameraNotice(title: "Your library needs attention", message: "POCKETROLL could not open its storage. Existing photos have not been reset. \(errorMessage)", actionTitle: "Try again") { attempt += 1 }
                    .padding(28)
            } else {
                ProgressView("Opening POCKETROLL").tint(PocketTheme.paper).foregroundStyle(PocketTheme.paper)
            }
        }
        .task(id: attempt) {
            guard session == nil else { return }
            errorMessage = nil
            do { session = try await AppDependencies.session() }
            catch { errorMessage = error.localizedDescription }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)) { _ in
            Task { await FilmEngine.shared.clearCaches() }
        }
    }
}
