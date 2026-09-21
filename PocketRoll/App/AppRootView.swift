import SwiftUI

struct AppRootView: View {
    var body: some View {
        ZStack {
            PocketTheme.graphite
                .ignoresSafeArea()
            #if DEBUG && targetEnvironment(simulator)
            if SimulatorCaptureFixture.reduceMotion {
                CameraScreen().environment(\.accessibilityReduceMotion, true)
            } else {
                CameraScreen()
            }
            #else
            CameraScreen()
            #endif
        }
    }
}
