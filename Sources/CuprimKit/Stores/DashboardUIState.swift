import Foundation
import Observation
import CuprimCore

/// UI-only state that must survive panel open/close (tab selection, etc.).
@MainActor
@Observable
final class DashboardUIState {
    var showsKeyboardFocus = false
    var selectedTab: ProviderTab = .overview
    /// Bumped by `PanelController.show()` so the dashboard's `ScrollView`
    /// resets to the top on every open — the hosting view is reused across
    /// show/hide, so a scroll position from a previous session would
    /// otherwise persist and clip the first card's header.
    var scrollResetToken = 0
}

enum ProviderTab: Hashable {
    case overview
    case provider(ProviderID)

    static func shortcut(_ key: String, enabled: (ProviderID) -> Bool) -> Self? {
        let id: ProviderID
        switch key {
        case "0": return .overview
        case "1": id = .claude
        case "2": id = .codex
        case "3": id = .cursor
        case "4": id = .grok
        case "5": id = .antigravity
        default: return nil
        }
        return enabled(id) ? .provider(id) : nil
    }
}
