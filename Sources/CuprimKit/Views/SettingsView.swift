import AppKit
import CuprimCore
import SwiftUI

struct SettingsView: View {
    @Bindable var preferences: PreferencesStore
    var usage: UsageStore?
    var notifications: NotificationCoordinator?

    private enum Page: String, CaseIterable {
        case general = "General"
        case providers = "Providers"
        case about = "About"
    }

    @State private var page = Page.general
    @State private var showAllProviders = false
    @State private var notificationsDenied = false

    var body: some View {
        VStack(spacing: 0) {
            Picker("Settings section", selection: $page) {
                ForEach(Page.allCases, id: \.self) { page in
                    Text(page.rawValue).tag(page)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .controlSize(.large)
            .padding(.vertical, 12)

            switch page {
            case .general:
                general
            case .providers:
                providers
            case .about:
                AboutView(inSettings: true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background { CuprimGlassBackground().ignoresSafeArea() }
        .onAppear(perform: refreshPermissions)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshPermissions()
        }
        .onChange(of: preferences.lowQuotaAlertsEnabled) { _, enabled in
            if enabled { notifications?.requestAuthorizationIfNeeded() }
        }
    }

    private var general: some View {
        Form {
            Section {
                Picker("Show quota", selection: $preferences.showUsedPercent) {
                    Text("Used").tag(true)
                    Text("Remaining").tag(false)
                }
                .pickerStyle(.menu)
                Toggle("Absolute reset times", isOn: $preferences.absoluteResetTimes)
            } header: {
                Text("Dashboard")
            }

            Section {
                Toggle("Launch at login", isOn: $preferences.launchAtLogin)
                    .disabled(preferences.launchAtLoginState == .unavailable)
                if preferences.launchAtLoginState == .requiresApproval {
                    Button("Open Login Items…") {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                }
                Picker("Auto-refresh", selection: $preferences.refreshMinutes) {
                    ForEach([1, 2, 5, 10, 15, 30], id: \.self) { minutes in
                        Text(minutes == 1 ? "Every minute" : "Every \(minutes) min").tag(minutes)
                    }
                }
                Toggle("Low-quota alerts", isOn: $preferences.lowQuotaAlertsEnabled)
                if preferences.lowQuotaAlertsEnabled && notificationsDenied {
                    Button("Open Notification Settings…") { notifications?.openSystemSettings() }
                }
            } header: {
                Text("Refresh and alerts")
            } footer: {
                VStack(alignment: .leading, spacing: 3) {
                    if let error = preferences.launchAtLoginError {
                        Text(error)
                    } else if preferences.launchAtLoginState == .unavailable {
                        Text("Launch at login requires a signed app.")
                    } else if preferences.launchAtLoginState == .requiresApproval {
                        Text("Approve Cuprim in Login Items to finish setup.")
                    }
                    Text("Alerts appear on this Mac at 20% and 5% remaining.")
                }
                .font(.caption)
                .foregroundStyle(Color.primary.opacity(0.76))
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .toggleStyle(.switch)
        .controlSize(.small)
        .scrollBounceBehavior(.basedOnSize)
    }

    private var providers: some View {
        let ids = preferences.settingsProviders(showAll: showAllProviders)
        return VStack(alignment: .leading, spacing: 7) {
            Text("Drag providers to set their order in the dashboard.")
                .font(.callout)
                .foregroundStyle(Color.primary.opacity(0.76))
            List {
                ForEach(ids) { id in
                    ProviderSettingsRow(
                        id: id,
                        isOn: Binding(
                            get: { preferences.isEnabled(id) },
                            set: { enabled in
                                preferences.setEnabled(id, enabled)
                                if enabled { Task { await usage?.refresh() } }
                            }
                        ),
                        status: usage?.presentation(for: id)
                    )
                    .contextMenu {
                        Button("Move Up") { move(id, by: -1, in: ids) }
                            .disabled(id == ids.first)
                        Button("Move Down") { move(id, by: 1, in: ids) }
                            .disabled(id == ids.last)
                    }
                    .accessibilityAction(named: "Move up") { move(id, by: -1, in: ids) }
                    .accessibilityAction(named: "Move down") { move(id, by: 1, in: ids) }
                }
                .onMove { source, destination in
                    preferences.moveSettingsProviders(from: source, to: destination, in: ids)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            .background(.quinary, in: RoundedRectangle(cornerRadius: 14))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .frame(maxHeight: CGFloat(ids.count) * 46)

            if showAllProviders || ids.count < preferences.orderedProviders.count {
                Button {
                    showAllProviders.toggle()
                } label: {
                    Label(showAllProviders ? "Show fewer providers" : "More providers",
                          systemImage: showAllProviders ? "chevron.up" : "chevron.down")
                        .foregroundStyle(Color.primary.opacity(0.8))
                        .frame(minHeight: 24)
                        .contentShape(Rectangle())
                }
                .accessibilityValue(showAllProviders ? "Expanded" : "Collapsed")
                .buttonStyle(.borderless)
                .font(.callout)
            }
            Divider()
            Toggle(isOn: $preferences.hideLoggedOutProviders) {
                Text("Hide signed-out providers")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            .controlSize(.small)
            .padding(.horizontal, 9)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private func move(_ id: ProviderID, by delta: Int, in ids: [ProviderID]) {
        guard let index = ids.firstIndex(of: id), ids.indices.contains(index + delta) else { return }
        preferences.moveSettingsProviders(from: IndexSet(integer: index), to: delta < 0 ? index - 1 : index + 2, in: ids)
    }

    private func refreshPermissions() {
        preferences.refreshLaunchAtLoginState()
        Task {
            await notifications?.refreshPermission()
            notificationsDenied = notifications?.permission == .denied
        }
    }
}

private struct ProviderSettingsRow: View {
    let id: ProviderID
    @Binding var isOn: Bool
    let status: ProviderPresentation?

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
            ProviderIconView(id: id, size: 21, foreground: id == .claude ? .orange : .primary)
                .opacity(isOn ? 1 : 0.55)
            Text(id.displayName).font(.body.weight(.medium)).accessibilityHidden(true)
            Spacer(minLength: 4)
            if isOn, let status {
                Text(caption(status))
                    .font(.caption)
                    .foregroundStyle(Color.primary.opacity(0.76))
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)
            }
            Toggle(id.displayName, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
        .frame(minHeight: 38)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(id.displayName)
        .accessibilityHint(isOn ? status.map(caption) ?? "" : "")
    }

    private func caption(_ status: ProviderPresentation) -> String {
        switch status {
        case .ready: "Connected"
        case .stale: "Saved usage"
        case let .signedOut(kind): kind == .sessionExpired ? "Session expired" : "Not signed in"
        case let .failed(kind, _): kind.userMessage
        case .loading: "Checking…"
        }
    }
}
