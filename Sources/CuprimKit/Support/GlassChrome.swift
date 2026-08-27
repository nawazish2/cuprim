import CuprimCore
import SwiftUI

/// Panel geometry, kept at their current — deliberately off-grid in places —
/// values. See `ae854e1`: `inset`/`cardPad`/`cardGap` etc. were hand-tuned
/// and re-gridding them to `Spacing` would visibly change the panel.
enum GlassChrome {
    static let panelCorner: CGFloat = Radius.large
    static let cardCorner: CGFloat = Radius.medium
    static let panelWidth: CGFloat = 288
    static let panelHeight: CGFloat = 380
    static let outerPad: CGFloat = 0
    static let inset: CGFloat = 10
    static let cardPad: CGFloat = 10
    static let cardGap: CGFloat = 6
    static let scrollBottomPad: CGFloat = 10
    static let meterHeight: CGFloat = 6
    static let providerIconSize: CGFloat = 16
}

struct GlassPanelBackground: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: GlassChrome.panelCorner, style: .continuous)

        GlassEffectContainer {
            content
                .background {
                    if reduceTransparency {
                        shape.fill(Color(nsColor: .windowBackgroundColor))
                    }
                }
                .modifier(OptionalGlassEffect(enabled: !reduceTransparency, shape: shape))
                .overlay {
                    shape.strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.5)
                }
                .clipShape(shape)
        }
    }
}

private struct OptionalGlassEffect<S: Shape>: ViewModifier {
    let enabled: Bool
    let shape: S

    func body(content: Content) -> some View {
        if enabled {
            content.glassEffect(.regular, in: shape)
        } else {
            content
        }
    }
}

struct GroupedCardBackground: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: GlassChrome.cardCorner, style: .continuous)
        let fill: AnyShapeStyle = contrast == .increased
            ? AnyShapeStyle(Surface.cardIncreasedContrast)
            : AnyShapeStyle(Surface.card)
        content
            .background {
                shape.fill(reduceTransparency ? AnyShapeStyle(Color(nsColor: .controlBackgroundColor)) : fill)
            }
            .overlay {
                shape.strokeBorder(Surface.cardStroke, lineWidth: contrast == .increased ? 1 : 0.5)
            }
    }
}

extension View {
    func cuprimGlassPanel() -> some View {
        modifier(GlassPanelBackground())
    }

    func cuprimGroupedCard() -> some View {
        modifier(GroupedCardBackground())
    }
}
