import AppKit
import SwiftUI

/// Spacing scale used across the panel, Settings, and About. Codifies values
/// already on screen — `inset`/`cardPad`/`cardGap`/etc. stay at their
/// deliberately-tuned off-grid values (see `GlassChrome`) rather than being
/// re-gridded here.
enum Spacing {
    static let xs: CGFloat = 2
    static let s: CGFloat = 4
    static let m: CGFloat = 8
    static let l: CGFloat = 12
    static let xl: CGFloat = 16
}

/// Corner radii shared across cards, wells, and the panel shell.
/// `.continuous` everywhere.
enum Radius {
    static let small: CGFloat = 6
    static let medium: CGFloat = 10
    static let large: CGFloat = 14
}

/// Typography roles. `.system(size:)` is reserved for icon glyph sizing that
/// scales from a caller-supplied dimension — everything that renders body
/// text goes through a named role here instead of a raw point size.
enum Typo {
    static let panelTitle: Font = .headline.weight(.semibold)
    // `.largeTitle` is 26pt on macOS, matching the 28pt literal this replaced.
    // `.title2` would be 17pt — a ~40% shrink of the About window's app name.
    static let windowTitle: Font = .largeTitle.weight(.semibold)
    static let bodyText: Font = .body
    static let bodySecondary: Font = .callout
    static let providerName: Font = .subheadline.weight(.semibold)
    static let rowLabel: Font = .callout
    static let metricLabel: Font = .caption
    static let metricValue: Font = .system(.callout).monospacedDigit().weight(.bold)
    static let caption: Font = .caption2
    static let footnote: Font = .caption2.weight(.medium)
}

/// Surface fills/strokes. System hierarchical styles (`.quaternary`,
/// `.tertiary`, `.quinary`) replace hand-rolled `Color.primary.opacity(_:)`
/// ramps wherever the role and rendered value genuinely line up — they're
/// contrast- and appearance-adaptive for free. A handful of one-off
/// ternaries (segmented tab track/pill, meter track) don't correspond to any
/// of those roles; those are named here too, but left at their current
/// pixel values rather than forced onto a system style that would visibly
/// move them.
enum Surface {
    static let card: HierarchicalShapeStyle = .quaternary
    static let cardIncreasedContrast = Color.primary.opacity(0.08)
    static let cardStroke: HierarchicalShapeStyle = .tertiary
    static let hover: HierarchicalShapeStyle = .quinary
    static let pressed: HierarchicalShapeStyle = .quaternary
    static let separator = Color(nsColor: .separatorColor)
    static let wellFill: HierarchicalShapeStyle = .quaternary

    /// Meter track background — same visual family as `wellFill` but a
    /// distinct element (a progress track, not an icon well), so it keeps
    /// its own name.
    static let meterTrack: HierarchicalShapeStyle = .quaternary
    static let meterTrackIncreasedContrast = Color.primary.opacity(0.18)

    /// Provider tab bar segmented control — bespoke, no system style
    /// matches these values.
    static let tabTrack = Color.primary.opacity(0.055)
    static let tabTrackIncreasedContrast = Color.primary.opacity(0.10)
    static let tabTrackStroke = Color.primary.opacity(0.08)
    static let tabTrackStrokeIncreasedContrast = Color.primary.opacity(0.18)
    static let tabSelected = Color.primary.opacity(0.16)
    static let tabSelectedIncreasedContrast = Color.primary.opacity(0.22)
}
