import AppKit
import CuprimCore
import Foundation

/// Menu-bar glyph states: calm template by default; badge only when needed; arc only while refreshing.
enum MenuBarIconKind: Equatable {
    case idle
    case warning
    case critical
    case error
    /// Refreshing uses a temporary rotating arc; angle is supplied separately.
    case refreshing
}

/// Builds the status-item image (template gauge + optional refresh arc).
@MainActor
enum MenuBarIcon {
    static let pointSize = NSSize(width: 18, height: 18)

    /// Highest-severity glance state from current usage (refresh handled by caller).
    static func resolve(usage: UsageStore) -> MenuBarIconKind {
        let severity = MenuBarTooltip.severity(
            worstUsedFraction: usage.worstUsedFraction,
            hasVisibleError: usage.visibleSnapshots.contains { $0.status.failureKind != nil },
            hasVisibleOK: usage.visibleSnapshots.contains {
                if case .ok = $0.status {
                    return true
                }; return false
            },
            isRefreshing: usage.isRefreshing
        )
        switch severity {
        case .idle: return .idle
        case .warning: return .warning
        case .critical: return .critical
        case .error: return .error
        case .refreshing: return .refreshing
        }
    }

    /// Compose the status item image for the given kind and optional refresh phase (0…1).
    static func image(kind: MenuBarIconKind, refreshPhase: CGFloat = 0) -> NSImage {
        switch kind {
        case .idle:
            return templateGaugeImage() ?? symbolFallback()
        case .warning:
            return badgedGauge(symbol: "exclamationmark", accessibilityDescription: "Warning")
        case .critical:
            return badgedGauge(symbol: "exclamationmark.square.fill", accessibilityDescription: "Limit Reached")
        case .error:
            return badgedGauge(symbol: "xmark", accessibilityDescription: "Unavailable")
        case .refreshing:
            return composed(refreshPhase: refreshPhase)
        }
    }

    // MARK: - Template gauge asset

    /// Immutable source image, assembled from disk once per process. Callers
    /// that need a mutable copy (e.g. to toggle `isTemplate`) must copy it —
    /// never mutate this shared instance in place.
    private static let cachedGaugeSource: NSImage? = {
        let point = pointSize
        let image = NSImage(size: point)
        image.isTemplate = true

        let scales: [String] = ["MenuBarIcon", "MenuBarIcon@2x", "MenuBarIcon@3x"]

        var added = false
        for name in scales {
            guard let url = AppResources.url(name: name, ext: "png", subdirectory: "MenuBar"),
                  let data = try? Data(contentsOf: url),
                  let rep = NSBitmapImageRep(data: data)
            else { continue }
            rep.size = point
            image.addRepresentation(rep)
            added = true
        }

        if !added {
            guard let base = AppResources.image(name: "MenuBarIcon", subdirectory: "MenuBar")
                ?? AppResources.image(name: "MenuBarIcon-16", subdirectory: "MenuBar")
            else { return nil }
            base.size = point
            base.isTemplate = true
            return base
        }
        return image
    }()

    static func templateGaugeImage() -> NSImage? {
        guard let source = cachedGaugeSource else { return nil }
        // swiftlint:disable:next force_cast
        return source.copy() as! NSImage
    }

    /// Badged variants are template images (appearance-independent) and the
    /// base gauge already covers every backing scale factor, so a plain
    /// per-symbol cache is safe with no invalidation needed.
    private static var badgedGaugeCache: [String: NSImage] = [:]

    private static func badgedGauge(symbol: String, accessibilityDescription: String) -> NSImage {
        if let cached = badgedGaugeCache[symbol] {
            return cached
        }
        let size = pointSize
        // Read the gauge once here, outside the draw closure — AppKit
        // re-invokes an NSImage(size:flipped:) drawing block on every
        // representation/scale request, so calling templateGaugeImage()
        // from inside it would re-hit this on ordinary redraws too.
        let gauge = templateGaugeImage()
        let image = NSImage(size: size, flipped: false) { rect in
            gauge?.draw(in: rect.insetBy(dx: 0.5, dy: 0.5), from: .zero, operation: .sourceOver, fraction: 1)
            let badge = NSImage(systemSymbolName: symbol, accessibilityDescription: accessibilityDescription)
            let badgeRect = NSRect(x: rect.maxX - 7.5, y: 0.5, width: 7, height: 7)
            badge?.draw(in: badgeRect, from: .zero, operation: .sourceOver, fraction: 1)
            return true
        }
        image.isTemplate = true
        badgedGaugeCache[symbol] = image
        return image
    }

    private static func composed(refreshPhase: CGFloat) -> NSImage {
        let size = pointSize
        // Draw at 3× for sharpness, present at 18pt.
        let scale: CGFloat = 3
        let px = NSSize(width: size.width * scale, height: size.height * scale)

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(px.width),
            pixelsHigh: Int(px.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            return templateGaugeImage() ?? symbolFallback()
        }

        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        if let ctx = NSGraphicsContext(bitmapImageRep: rep) {
            NSGraphicsContext.current = ctx
            ctx.imageInterpolation = .high
            ctx.shouldAntialias = true

            let rect = NSRect(origin: .zero, size: size)
            NSColor.clear.setFill()
            rect.fill()

            if let gauge = templateGaugeImage() {
                // Draw the raw template artwork unmodified: for a template
                // image, only each pixel's alpha feeds AppKit's later
                // auto-tinting mask — RGB is irrelevant — so no manual
                // color baking is needed (or wanted) here.
                let gaugeRect = rect.insetBy(dx: 0.5, dy: 0.5)
                gauge.draw(in: gaugeRect, from: .zero, operation: .sourceOver, fraction: 1.0)
            }

            drawRefreshArc(in: rect, phase: refreshPhase)
        }
        NSGraphicsContext.restoreGraphicsState()

        let image = NSImage(size: size)
        image.addRepresentation(rep)
        // Keep this a template image so AppKit auto-tints it (and inverts
        // correctly on highlight), matching every other icon state.
        image.isTemplate = true
        return image
    }

    private static func drawRefreshArc(in rect: NSRect, phase: CGFloat) {
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) * 0.46
        let start = phase * 360.0
        let end = start + 270.0

        let path = NSBezierPath()
        path.appendArc(
            withCenter: center,
            radius: radius,
            startAngle: start,
            endAngle: end,
            clockwise: false
        )
        path.lineWidth = 1.15
        path.lineCapStyle = .round
        // Only alpha matters here: this bitmap ends up inside a template
        // image, so AppKit re-tints every non-transparent pixel regardless
        // of its RGB value at draw time.
        NSColor.black.withAlphaComponent(0.85).setStroke()
        path.stroke()
    }

    private static func symbolFallback() -> NSImage {
        let names = [AppSymbols.app, AppSymbols.appFallback, "cup.and.saucer", "circle.fill"]
        for name in names {
            if let image = NSImage(systemSymbolName: name, accessibilityDescription: "Cuprim") {
                let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .medium)
                let configured = image.withSymbolConfiguration(config) ?? image
                configured.isTemplate = true
                configured.size = pointSize
                return configured
            }
        }
        let image = NSImage(size: pointSize)
        image.lockFocus()
        NSColor.black.setFill()
        NSBezierPath(roundedRect: NSRect(x: 2, y: 2, width: 14, height: 14), xRadius: 3, yRadius: 3).fill()
        image.unlockFocus()
        image.isTemplate = true
        return image
    }
}
