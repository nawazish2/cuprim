import AppKit
import SwiftUI

/// Open-source About panel: icon, name, version, credit, GitHub.
struct AboutView: View {
    var inSettings = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: inSettings ? 12 : 36)

            appIcon
                .frame(width: inSettings ? 76 : 96, height: inSettings ? 76 : 96)
                // A drop shadow stays dark in both appearances — `Color.primary`
                // would invert to white and read as a glow in dark mode. Only the
                // opacity changes, since dark backdrops need a deeper shadow.
                .shadow(color: .black.opacity(colorScheme == .dark ? 0.44 : 0.24), radius: 16, y: 6)
                .accessibilityHidden(true)

            Text("Cuprim")
                .font(Typo.windowTitle)
                .padding(.top, inSettings ? 12 : 20)

            Text(OpenSourceInfo.versionString)
                .font(Typo.bodyText)
                .foregroundStyle(Color.primary.opacity(0.76))
                .padding(.top, 6)

            Text("Private · No telemetry · MIT")
                .font(Typo.bodySecondary)
                .foregroundStyle(Color.primary.opacity(0.76))
                .padding(.top, 10)

            VStack(spacing: 8) {
                HStack(spacing: 4) {
                    Text("Created by")
                        .foregroundStyle(Color.primary.opacity(0.76))
                    Link(OpenSourceInfo.authorName, destination: OpenSourceInfo.authorURL)
                }

                HStack(spacing: 4) {
                    Text("Open source on")
                        .foregroundStyle(Color.primary.opacity(0.76))
                    Link("GitHub", destination: OpenSourceInfo.repositoryURL)
                }
            }
            .font(Typo.bodyText)
            .padding(.top, inSettings ? 14 : 22)

            if inSettings {
                Button("Check for Updates…") { OpenSourceInfo.checkForUpdates() }
                    .buttonStyle(.glass)
                    .padding(.top, 18)
            }

            Spacer(minLength: inSettings ? 12 : 36)
        }
        .frame(width: inSettings ? nil : 320, height: inSettings ? nil : 360)
        .background(inSettings ? Color.clear : Color(nsColor: .windowBackgroundColor))
    }

    @ViewBuilder
    private var appIcon: some View {
        if let image = AppIconImage.aboutImage() {
            Image(nsImage: image)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.14, green: 0.16, blue: 0.19),
                                Color(red: 0.05, green: 0.06, blue: 0.08),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 42, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color(red: 0.0, green: 0.45, blue: 0.92),
                                Color(red: 0.0, green: 0.35, blue: 0.85),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
        }
    }
}

enum AppIconImage {
    /// Prefer the packaged Dock/Finder icon for About + Dock consistency.
    @MainActor
    static func aboutImage() -> NSImage? {
        if let named = NSImage(named: "AppIcon") {
            return named
        }
        if let about = AppResources.image(name: "AppIcon-About", subdirectory: "AppIcon") {
            return about
        }
        if let master = AppResources.image(name: "AppIcon-1024", subdirectory: "AppIcon") {
            return master
        }
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let image = NSImage(contentsOf: url)
        {
            return image
        }
        return NSApplication.shared.applicationIconImage
    }
}
