import SwiftUI

enum GlassChrome {
    static let panelCorner: CGFloat = 22
    static let panelWidth: CGFloat = 288
    static let headerHeight: CGFloat = 46
    static let segmentHeight: CGFloat = 28
    static let rowHeight: CGFloat = 65
    static let scrollPadding: CGFloat = 5
    static let footerHeight: CGFloat = 40

    static func panelHeight(rows: Int, expanded: Bool) -> CGFloat {
        let chrome = headerHeight + segmentHeight + footerHeight + 2 * scrollPadding
        if expanded { return 420 }
        let count = rows == 0 ? 4 : min(rows, 4)
        return chrome + CGFloat(count) * rowHeight
    }
    static let inset: CGFloat = 15
}

/// A single native material for both windows. The system supplies its appearance.
struct CuprimGlassBackground: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: GlassChrome.panelCorner, style: .continuous)
        if reduceTransparency {
            shape.fill(Color(nsColor: .windowBackgroundColor))
        } else {
            Color.clear.glassEffect(.regular, in: shape)
        }
    }
}

/// Keep the focus indicator inside the clipped panel and the scroll viewport.
struct DashboardFocus: ViewModifier {
    let action: () -> Void
    @Environment(DashboardUIState.self) private var uiState
    @FocusState private var focused: Bool

    func body(content: Content) -> some View {
        content
            .focusable()
            .focused($focused)
            .focusEffectDisabled()
            .onKeyPress(keys: [.space, .return]) { _ in
                guard uiState.showsKeyboardFocus else { return .ignored }
                action()
                return .handled
            }
            .overlay {
                if focused && uiState.showsKeyboardFocus {
                    RoundedRectangle(cornerRadius: 9)
                        .strokeBorder(Color(nsColor: .keyboardFocusIndicatorColor), lineWidth: 2)
                        .padding(.horizontal, -4)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }
}

extension View {
    func cuprimGlassPanel() -> some View {
        background { CuprimGlassBackground() }
            .clipShape(RoundedRectangle(cornerRadius: GlassChrome.panelCorner, style: .continuous))
    }
}
