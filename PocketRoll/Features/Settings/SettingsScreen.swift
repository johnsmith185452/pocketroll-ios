import SwiftUI

struct SettingsScreen: View {
    @Bindable var preferences: AppPreferences
    @Environment(\.dismiss) private var dismiss
    private let links = AppLinks.configured

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    TechnicalLabel("POCKETROLL / PREFERENCES")
                    Text("Make it yours.").font(.system(.largeTitle, design: .monospaced, weight: .medium))
                    VStack(alignment: .leading, spacing: 16) {
                        Toggle("Shutter haptics", isOn: $preferences.hapticsEnabled).frame(minHeight: 44).accessibilityIdentifier("settings.haptics")
                        Toggle("Mechanical sound", isOn: $preferences.soundEnabled).frame(minHeight: 44).accessibilityIdentifier("settings.sound")
                        Text("Optional sound respects Silent mode. The system camera sound is unchanged.")
                            .font(.footnote).foregroundStyle(PocketTheme.secondary)
                        Toggle("Shake to develop", isOn: $preferences.shakeEnabled).frame(minHeight: 44).accessibilityIdentifier("settings.shake")
                        Text("Waiting and holding always work. Motion is used only while a print develops.")
                            .font(.footnote).foregroundStyle(PocketTheme.secondary)
                    }
                    .tint(PocketTheme.accent)
                    Rectangle().fill(PocketTheme.hairline).frame(height: 1)
                    TechnicalLabel("YOUR PHOTOS / YOUR DEVICE")
                    Text("Originals and Rolls stay in POCKETROLL on this device and may be included in your device backup. No account, analytics or advertising.")
                    Text("Save adds a processed copy to Photos. Share sends a processed copy only to the service you choose. Exported JPEGs exclude location metadata. Other apps and your Photos or backup settings control those copies.")
                    Text("Deleting a print removes its original and processed files from Rolls. It does not remove copies you saved or shared elsewhere.")
                    if let policy = links.privacyPolicy {
                        publicLink("Privacy policy", destination: policy, identifier: "settings.privacy-policy")
                    }
                    if let support = links.support {
                        publicLink("Support", destination: support, identifier: "settings.support")
                    }
                    Text("POCKET 01 + P400 / MILK / MONO\nIncluded. No purchases.")
                        .font(.system(.footnote, design: .monospaced)).foregroundStyle(PocketTheme.secondary)
                }
                .font(.body)
                .padding(28).frame(maxWidth: 520).frame(maxWidth: .infinity)
            }
            .background(PocketTheme.graphite).foregroundStyle(PocketTheme.paper)
            .toolbarBackground(PocketTheme.graphite, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Close") { dismiss() }.accessibilityIdentifier("settings.close") } }
        }
        .preferredColorScheme(.dark)
    }

    private func publicLink(_ title: String, destination: URL, identifier: String) -> some View {
        Link(destination: destination) {
            HStack {
                Text(title)
                Spacer()
                Image(systemName: "arrow.up.right").accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .foregroundStyle(PocketTheme.paper)
        .accessibilityIdentifier(identifier)
    }
}
