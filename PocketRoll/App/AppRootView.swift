import SwiftUI

struct AppRootView: View {
    var body: some View {
        ZStack {
            PocketTheme.graphite
                .ignoresSafeArea()
            CameraScreen()
        }
    }
}
