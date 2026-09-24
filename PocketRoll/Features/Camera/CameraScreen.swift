import SwiftUI

struct CameraScreen: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.openURL) private var openURL
    let model: CameraController
    let library: LibraryController
    @State private var panel: CameraPanel?

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: PocketTheme.Space.section) {
                    CameraHUD(stock: model.film, camera: model.camera)
                    #if DEBUG && targetEnvironment(simulator)
                    if SimulatorCaptureFixture.isEnabled {
                        TechnicalLabel("SIMULATOR TEST FRAME", color: PocketTheme.accent)
                            .accessibilityIdentifier("camera.fixtureLabel")
                    }
                    #endif

                    ViewfinderHousing {
                        viewfinder
                    }
                    .frame(height: expandsNotice ? nil : previewHeight(in: geometry.size))
                    .frame(minHeight: previewHeight(in: geometry.size))
                    .overlay { ShutterPulse(sequence: model.shutterSequence) }
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Viewfinder")

                    HStack {
                        TechnicalLabel(model.phase.statusLabel)
                        Spacer()
                        if !model.phase.ownsPhoto { shelfButton; zoomControl }
                    }
                    .frame(minHeight: 44)

                    if model.phase.ownsPhoto {
                        Group {
                            if case .developing = model.phase {
                                DevelopmentControls(model: model.development)
                            } else if case .revealed = model.phase {
                                VStack(spacing: 16) {
                                    FilmPicker(selection: model.film) { stock in
                                        guard case .revealed(let photo) = model.phase else { return }
                                        Task {
                                            if await library.selectFilm(stock, for: photo.id) { model.selectFilm(stock) }
                                        }
                                    }
                                    .disabled(library.isMutating)
                                    ViewThatFits(in: .horizontal) {
                                        HStack(spacing: 20) { nextPhoto; rollsButton }
                                        VStack(spacing: 12) { nextPhoto; rollsButton }
                                    }
                                    if let error = library.errorMessage {
                                        Text(error).font(.footnote).foregroundStyle(PocketTheme.accent)
                                    }
                                }
                            } else if case .saveFailed = model.phase {
                                Text("Retry when you’re ready.")
                                    .font(.footnote)
                                    .foregroundStyle(PocketTheme.secondary)
                            } else {
                                ProgressView().tint(PocketTheme.paper)
                            }
                        }
                        .frame(minHeight: 82)
                    } else {
                        HStack(spacing: 32) {
                            rollsButton
                            Spacer(minLength: 0)
                            ShutterButton(isEnabled: model.phase.allowsCapture) {
                                Task { await model.capture() }
                            }
                            Spacer(minLength: 0)
                            flashControl
                        }
                    }

                    Rectangle()
                        .fill(PocketTheme.hairline)
                        .frame(height: 1)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, PocketTheme.Space.outer)
                .padding(.vertical, PocketTheme.Space.regular)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .clipped()
            .accessibilityIdentifier("camera.scroll")
        }
        .task { await model.setActive(scenePhase == .active && panel == nil) }
        .onChange(of: scenePhase) { _, phase in
            Task { await model.setActive(phase == .active && panel == nil) }
        }
        .onChange(of: panel) { previous, presented in
            Task {
                if previous == .rolls, presented == nil, case .revealed(let photo) = model.phase, library.hasLoaded {
                    if let saved = library.photos.first(where: { $0.id == photo.id }) { model.selectFilm(saved.film) }
                    else { await model.nextPhoto() }
                }
                await model.setActive(scenePhase == .active && presented == nil)
            }
        }
        .sheet(item: $panel) { presented in
            switch presented {
            case .rolls: RollsScreen(library: library)
            case .shelf: CameraShelfScreen(selected: model.camera, select: model.selectCamera)
            }
        }
    }

    private var expandsNotice: Bool {
        guard dynamicTypeSize.isAccessibilitySize else { return false }
        switch model.phase {
        case .permissionRequired, .error, .interrupted, .suspended, .saveFailed: return true
        default: return false
        }
    }

    @ViewBuilder private var viewfinder: some View {
        switch model.phase {
        case .ready, .focusing, .capturing:
            if let source = model.previewSource {
                CameraPreview(source: source, focus: { point in
                    Task { await model.focus(x: point.x, y: point.y) }
                }, rotationChanged: { model.captureRotation = $0 })
                .accessibilityLabel("Live camera preview")
                .accessibilityAction(named: "Focus in the center") {
                    Task { await model.focus(x: 0.5, y: 0.5) }
                }
            }
            #if DEBUG && targetEnvironment(simulator)
            if SimulatorCaptureFixture.isEnabled {
                Image(uiImage: SimulatorCaptureFixture.image)
                    .resizable()
                    .scaledToFill()
                    .clipped()
                    .accessibilityLabel("Simulated color target, not a camera feed")
            }
            #endif
            if model.phase.isCapturing { ProgressView().tint(PocketTheme.paper) }
        case .booting, .processing:
            ProgressView(model.phase == .booting ? "Opening camera" : "Keeping your original")
                .tint(PocketTheme.paper)
                .foregroundStyle(PocketTheme.paper)
        case .permissionRequired(let permission):
            permissionNotice(permission)
        case .error(let message):
            CameraNotice(title: "Camera unavailable", message: message, actionTitle: "Try again") {
                Task { await model.openCamera() }
            }
        case .interrupted:
            CameraNotice(title: "Camera interrupted", message: "The camera will resume when it becomes available.", actionTitle: "Try again") {
                Task { await model.openCamera() }
            }
        case .suspended:
            CameraNotice(title: "Camera paused", message: "Return to POCKETROLL to continue.")
        case .saveFailed(_, let message):
            CameraNotice(title: "Keep this photo safe", message: "Your photo is still in memory. Keep POCKETROLL open, make space if needed, then retry. \(message)", actionTitle: "Retry save") {
                Task { await model.retrySave() }
            }
        case .ejecting(let photo), .developing(let photo), .revealed(let photo):
            PhotoEjectionScene(photo: photo, isEjecting: isEjecting, developmentProgress: developmentProgress, stock: model.film) { model.finishEjection(for: $0) }
        }
    }

    private var isEjecting: Bool {
        if case .ejecting = model.phase { return true }
        return false
    }

    private var developmentProgress: Double {
        switch model.phase {
        case .ejecting: 0
        case .developing: model.development.progress.value
        default: 1
        }
    }

    @ViewBuilder private func permissionNotice(_ permission: CameraAuthorization) -> some View {
        switch permission {
        case .notDetermined:
            CameraNotice(title: "Let the light in.", message: "Allow camera access to take your first photo with POCKET 01.", actionTitle: "Enable camera") {
                Task { await model.requestPermission() }
            }
        case .denied:
            CameraNotice(title: "Camera access is off", message: "Allow camera access for POCKETROLL in Settings.", actionTitle: "Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        case .restricted:
            CameraNotice(title: "Camera access is restricted", message: "Device restrictions currently prevent POCKETROLL from using this camera.")
        case .authorized:
            EmptyView()
        }
    }

    private var zoomControl: some View {
        Menu {
            ForEach([1.0, 1.5, 2.0, 3.0].filter { $0 <= model.maximumZoom }, id: \.self) { zoom in
                Button("\(zoom.formatted())×") { Task { await model.setZoom(zoom) } }
            }
        } label: {
            Text("\(model.zoomFactor.formatted())×")
                .font(.system(.callout, design: .monospaced))
                .frame(minWidth: 44, minHeight: 44)
                .foregroundStyle(PocketTheme.paper)
        }
        .disabled(!model.phase.allowsCapture)
        .accessibilityLabel("Zoom")
        .accessibilityValue("\(model.zoomFactor.formatted()) times")
    }

    private var flashControl: some View {
        Menu {
            ForEach(model.flashModes, id: \.self) { mode in
                Button(mode.rawValue.capitalized) { model.flash = mode }
            }
        } label: {
            Image(systemName: model.flash == .off ? "bolt.slash" : "bolt")
                .font(.system(size: 19, weight: .light))
                .frame(width: 44, height: 44)
                .foregroundStyle(PocketTheme.paper)
        }
        .disabled(!model.phase.allowsCapture || model.flashModes.count < 2)
        .accessibilityLabel("Flash")
        .accessibilityValue(model.flash.rawValue)
    }

    private func previewHeight(in size: CGSize) -> CGFloat {
        // Make room for development/film controls once the original is safely stored.
        let controlsHeight: CGFloat
        switch model.phase {
        case .ejecting, .developing, .revealed: controlsHeight = 390
        default: controlsHeight = 270
        }
        return min(max(size.height - controlsHeight, 220), max(size.width - 56, 0) * 4 / 3)
    }

    private var nextPhoto: some View {
        InstrumentButton(title: "Next photo") { Task { await model.nextPhoto() } }
            .accessibilityIdentifier("photo.next")
            .disabled(library.isMutating)
    }

    private var rollsButton: some View {
        Button { panel = .rolls } label: {
            Image(systemName: "rectangle.stack")
                .font(.system(size: 19, weight: .light))
                .frame(width: PocketTheme.minimumTouchTarget, height: PocketTheme.minimumTouchTarget)
        }
        .foregroundStyle(PocketTheme.paper)
        .disabled(library.isMutating)
        .accessibilityLabel("Rolls")
        .accessibilityIdentifier("camera.rolls")
    }

    private var shelfButton: some View {
        Button { panel = .shelf } label: {
            Image(systemName: "camera.on.rectangle")
                .font(.system(size: 19, weight: .light))
                .frame(width: 44, height: 44)
        }
        .foregroundStyle(PocketTheme.paper)
        .accessibilityLabel("Camera Shelf")
        .accessibilityIdentifier("camera.shelf")
    }

    private enum CameraPanel: String, Identifiable {
        case rolls, shelf
        var id: String { rawValue }
    }
}
