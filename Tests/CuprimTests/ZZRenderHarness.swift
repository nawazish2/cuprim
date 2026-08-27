import XCTest
import SwiftUI
import AppKit
import CuprimCore
import CuprimProviders
@testable import CuprimKit

@MainActor
final class ZZRenderHarness: XCTestCase {
    private func snap(_ id: ProviderID, _ metrics: [Metric]) -> ProviderSnapshot {
        ProviderSnapshot(
            id: id,
            planName: "Max 20x",
            metrics: metrics,
            status: .ok,
            fetchedAt: Date()
        )
    }

    private func render(_ name: String, scheme: ColorScheme, @ViewBuilder _ view: () -> some View) {
        let host = VStack(spacing: 10) { view() }
            .padding(14)
            .frame(width: GlassChrome.panelWidth)
            .background(scheme == .dark ? Color(white: 0.13) : Color(white: 0.93))
            .environment(\.colorScheme, scheme)
        let renderer = ImageRenderer(content: host)
        renderer.scale = 2
        guard let image = renderer.nsImage,
              let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            XCTFail("render failed for \(name)")
            return
        }
        let dir = URL(fileURLWithPath: "/private/tmp/claude-501/-Users-nawazish-Developer-tokenbar/0a3e4946-02e3-4410-afdd-18af850808af/scratchpad")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? png.write(to: dir.appendingPathComponent("\(name).png"))
    }

    func testRenderSparklineCards() throws {
        let reset = Date().addingTimeInterval(3 * 3600)
        let climbing: [Double?] = [0.12, 0.18, 0.21, 0.30, 0.34, 0.41, 0.52, 0.58, 0.66, 0.71]
        let flat: [Double?] = [0.44, 0.45, 0.44, 0.46, 0.45, 0.45, 0.46, 0.44]
        let gappy: [Double?] = [0.20, 0.26, nil, nil, 0.55, 0.61, nil, 0.80, 0.86]
        let two: [Double?] = [0.30, 0.90]

        let metrics = [
            Metric(id: "session", label: "5-hour limit", usedFraction: 0.71, resetsAt: reset),
            Metric(id: "weekly", label: "Weekly limit", usedFraction: 0.45, resetsAt: reset),
            Metric(id: "opus", label: "Weekly Opus", usedFraction: 0.86, resetsAt: reset)
        ]
        let s = snap(.claude, metrics)
        let samples: (String) -> [Double?] = { id in
            switch id {
            case "session": return climbing
            case "weekly": return flat
            case "opus": return gappy
            default: return two
            }
        }
        let projection: (String) -> BurnProjection = { id in
            id == "opus"
                ? .exhausts(at: Date().addingTimeInterval(3600), beforeReset: 2 * 3600)
                : .withinLimit(projectedUsedAtReset: 0.82)
        }

        for scheme in [ColorScheme.dark, .light] {
            render("card-\(scheme == .dark ? "dark" : "light")", scheme: scheme) {
                ProviderCardView(
                    id: .claude,
                    presentation: .ready(s),
                    snapshot: s,
                    samples: samples,
                    projection: projection
                )
            }
        }

        // Sparkline in isolation, blown up, to judge the stroke itself.
        render("sparkline-cases", scheme: .dark) {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array([climbing, flat, gappy, two].enumerated()), id: \.offset) { _, values in
                    SparklineView(values: values, tint: GlassChrome.usageBlue, height: 28)
                        .frame(width: 240)
                        .border(Color.white.opacity(0.15))
                }
            }
        }
    }
}

// MARK: - Full panel

@MainActor
final class ZZPanelHarness: XCTestCase {
    private func renderPanel(_ name: String, scheme: ColorScheme) async {
        let suite = "cuprim.render.\(UUID().uuidString)"
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let defaults = UserDefaults(suiteName: suite)!
        let preferences = PreferencesStore(defaults: defaults, launchAtLogin: RenderStubLaunch())
        preferences.completeFirstLaunch()

        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("cuprim-render-\(UUID().uuidString)", isDirectory: true)
        let reset = Date().addingTimeInterval(4 * 24 * 3600)
        let cursor = ProviderSnapshot(
            id: .cursor,
            planName: "Pro",
            metrics: [
                Metric(id: "auto", label: "Auto", usedFraction: 0.27, resetsAt: reset),
                Metric(id: "api", label: "API", usedFraction: 0.09, resetsAt: reset),
                Metric(id: "total", label: "Total", usedFraction: 0.18, resetsAt: reset)
            ],
            status: .ok,
            fetchedAt: Date().addingTimeInterval(-12 * 60)
        )
        for id in ProviderID.allCases {
            preferences.setEnabled(id, id == .cursor)
        }
        let usage = UsageStore(
            providers: [RenderProvider(.cursor, cursor)],
            cache: SnapshotCache(directory: tmp),
            history: UsageHistoryStore(directory: tmp.appendingPathComponent("h")),
            notifications: RenderStubAlerter(),
            preferences: preferences
        )
        await usage.refresh()

        let view = DashboardView(
            usage: usage,
            preferences: preferences,
            uiState: DashboardUIState(),
            onOpenSettings: {},
            onQuit: {}
        )
        .environment(\.colorScheme, scheme)

        // ImageRenderer cannot rasterize `glassEffect`/`.thinMaterial` and
        // returns a blank image, so snapshot a real NSHostingView instead.
        let host = NSHostingView(rootView: view)
        host.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
        host.frame = CGRect(origin: .zero, size: host.fittingSize)
        host.layoutSubtreeIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else {
            XCTFail("panel render failed")
            return
        }
        host.cacheDisplay(in: host.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else {
            XCTFail("panel encode failed")
            return
        }
        let dir = URL(fileURLWithPath: "/private/tmp/claude-501/-Users-nawazish-Developer-tokenbar/0a3e4946-02e3-4410-afdd-18af850808af/scratchpad")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? png.write(to: dir.appendingPathComponent("\(name).png"))
    }

    func testRenderPanel() async {
        await renderPanel("panel-dark", scheme: .dark)
        await renderPanel("panel-light", scheme: .light)
    }
}

private final class RenderProvider: ProviderRuntime, @unchecked Sendable {
    let id: ProviderID
    private let snapshot: ProviderSnapshot
    init(_ id: ProviderID, _ snapshot: ProviderSnapshot) {
        self.id = id
        self.snapshot = snapshot
    }
    func refresh() async throws -> ProviderSnapshot { snapshot }
}

private struct RenderStubLaunch: LaunchAtLoginControlling {
    var state: LaunchAtLoginState { .unavailable }
    func setEnabled(_ enabled: Bool) throws {}
}

private final class RenderStubAlerter: QuotaAlerting {
    func requestAuthorizationIfNeeded() {}
    func scheduleIfNeeded(snapshot: ProviderSnapshot) {}
}
