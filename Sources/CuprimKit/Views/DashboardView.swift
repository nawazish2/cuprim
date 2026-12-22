import AppKit
import CuprimCore
import SwiftUI

/// Native-minimal Liquid Glass panel — one glass shell, grouped data.
struct DashboardView: View {
    @Bindable var usage: UsageStore
    @Bindable var preferences: PreferencesStore
    @Bindable var uiState: DashboardUIState
    var onOpenSettings: () -> Void
    var onQuit: () -> Void
    var onHeightChange: (CGFloat) -> Void

    var panelHeight: CGFloat {
        GlassChrome.panelHeight(
            rows: usage.visibleProviderIDs.count,
            expanded: uiState.selectedTab != .overview || usage.isOffline || preferences.showsFirstLaunchSetup
        )
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var copiedCommand: String?

    var body: some View {
        VStack(spacing: 0) {
            header.frame(height: GlassChrome.headerHeight)
                .padding(.horizontal, GlassChrome.inset)
            QuotaModePicker(showUsed: $preferences.showUsedPercent)
                .frame(maxWidth: .infinity)
                .frame(height: GlassChrome.segmentHeight)
                .padding(.horizontal, GlassChrome.inset)

            ScrollView {
                VStack(spacing: 0) {
                    if usage.isOffline { offlineBanner }
                    switch uiState.selectedTab {
                    case .overview:
                        if preferences.showsFirstLaunchSetup { firstLaunchIntro }
                        if usage.visibleProviderIDs.isEmpty { emptyState }
                        ForEach(usage.visibleProviderIDs) { id in
                            ProviderRow(
                                id: id,
                                presentation: usage.presentation(for: id),
                                showUsed: preferences.showUsedPercent,
                                absolute: preferences.absoluteResetTimes
                            ) {
                                uiState.selectedTab = .provider(id)
                            }
                        }
                    case let .provider(id):
                        ProviderDetailView(
                            id: id,
                            presentation: usage.presentation(for: id),
                            showUsedPercent: preferences.showUsedPercent,
                            absoluteResets: preferences.absoluteResetTimes,
                            copiedCommand: copiedCommand,
                            onCopy: copy(_:),
                            onRefresh: { Task { await usage.refresh() } },
                            samples: { usage.recentSamples(for: id, metricID: $0) },
                            projection: { usage.burnProjection(for: id, metricID: $0) }
                        )
                    }
                }
                .padding(.vertical, GlassChrome.scrollPadding)
                .padding(.horizontal, GlassChrome.inset)
            }
            .scrollBounceBehavior(.basedOnSize)
            .id(uiState.selectedTab)
            .id(uiState.scrollResetToken)
            .accessibilityLabel(usage.isRefreshing ? "Refreshing usage" : "Usage")

            HStack {
                footerButton("Settings", "gearshape", "⌘,", .leading, onOpenSettings)
                    .keyboardShortcut(",", modifiers: .command)
                Spacer()
                footerButton("Quit", "power", "⌘Q", .trailing, onQuit)
                    .keyboardShortcut("q", modifiers: .command)
            }
            .frame(height: GlassChrome.footerHeight)
            .overlay(alignment: .top) { Divider() }
            .padding(.horizontal, GlassChrome.inset)
        }
        .frame(width: GlassChrome.panelWidth, height: panelHeight)
        .environment(uiState)
        .cuprimGlassPanel()
        .onChange(of: panelHeight) { _, height in onHeightChange(height) }
        .onChange(of: preferences.orderedProviders.filter { preferences.isEnabled($0) }) { _, enabled in
            if case let .provider(id) = uiState.selectedTab, !enabled.contains(id) {
                uiState.selectedTab = .overview
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: uiState.selectedTab)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: preferences.showUsedPercent)
    }

    private var header: some View {
        HStack(spacing: 7) {
            switch uiState.selectedTab {
            case .overview:
                Text("Cuprim")
            case let .provider(id):
                Button {
                    uiState.selectedTab = .overview
                } label: {
                    Image(systemName: "chevron.backward")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 28, height: 28)
                        .background(.quaternary, in: Circle())
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .modifier(DashboardFocus { uiState.selectedTab = .overview })
                .accessibilityLabel("Back to overview")
                ProviderIconView(id: id, size: 23, foreground: id == .claude ? .orange : .primary)
                Text(id.displayName)
            }
            Spacer(minLength: 0)
            TimelineView(.periodic(from: .now, by: 5)) { context in
                Text(QuotaFormatting.updatedLabel(for: usage.lastSuccessfulRefresh, relativeTo: context.date)
                    ?? (usage.isRefreshing ? "Checking…" : "No update"))
                    .font(.system(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.76))
            }
            Button {
                Task { await usage.refresh() }
            } label: {
                Image(systemName: AppSymbols.refresh)
                    .font(.system(size: 12, weight: .semibold))
                    .symbolEffect(.rotate, isActive: usage.isRefreshing && !reduceMotion)
                    .frame(width: 28, height: 28)
                    .background(.quaternary, in: Circle())
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .modifier(DashboardFocus { Task { await usage.refresh() } })
            .disabled(usage.isRefreshing)
            .help("Refresh (⌘R)")
            .keyboardShortcut("r", modifiers: .command)
            .accessibilityLabel(usage.isRefreshing ? "Refreshing" : "Refresh")
        }
        .font(.system(size: 14, weight: .semibold))
    }

    private func footerButton(_ title: String, _ icon: String, _ shortcut: String, _ alignment: Alignment, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                Text(title)
                Text(shortcut).font(.system(size: 11)).foregroundStyle(Color.primary.opacity(0.76))
            }
            .font(.system(size: 12, weight: .medium))
            .frame(minWidth: 86, minHeight: 34, alignment: alignment)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(DashboardFocus(action: action))
        .accessibilityLabel(title)
    }

    private var offlineBanner: some View {
        Text("You’re offline. Showing last saved usage.")
            .font(Typo.footnote)
            .foregroundStyle(Color.primary.opacity(0.76))
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Surface.hover)
            }
            .accessibilityLabel("Offline. Showing last saved usage.")
    }

    private var firstLaunchIntro: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Usage appears from apps already signed in on this Mac.")
                .font(Typo.metricLabel)
                .foregroundStyle(Color.primary.opacity(0.76))
                .fixedSize(horizontal: false, vertical: true)
            Button("Continue") {
                preferences.completeFirstLaunch()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .keyboardShortcut(.defaultAction)
        }
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Text("Nothing to show yet")
        } description: {
            Text("Enable a provider in Settings or sign in on this Mac.")
        } actions: {
            Button("Open Settings…", action: onOpenSettings)
        }
    }

    private func copy(_ command: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(command, forType: .string)
        copiedCommand = command
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.6))
            if copiedCommand == command {
                copiedCommand = nil
            }
        }
    }
}

/// The SwiftUI segmented picker hugs its labels on macOS. AppKit can distribute
/// both segments equally across the full width proposed by the dashboard.
private struct QuotaModePicker: NSViewRepresentable {
    @Binding var showUsed: Bool

    func makeCoordinator() -> Coordinator { Coordinator($showUsed) }

    func makeNSView(context: Context) -> NSSegmentedControl {
        let control = NSSegmentedControl(
            labels: ["Used", "Remaining"], trackingMode: .selectOne,
            target: context.coordinator, action: #selector(Coordinator.selectMode(_:))
        )
        control.segmentDistribution = .fillEqually
        control.segmentStyle = .automatic
        control.setAccessibilityLabel("Show quota")
        return control
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSSegmentedControl, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? nsView.intrinsicContentSize.width, height: GlassChrome.segmentHeight)
    }

    func updateNSView(_ control: NSSegmentedControl, context: Context) {
        context.coordinator.showUsed = $showUsed
        control.selectedSegment = showUsed ? 0 : 1
    }

    @MainActor
    final class Coordinator: NSObject {
        var showUsed: Binding<Bool>

        init(_ showUsed: Binding<Bool>) { self.showUsed = showUsed }

        @objc func selectMode(_ sender: NSSegmentedControl) {
            showUsed.wrappedValue = sender.selectedSegment == 0
        }
    }
}
