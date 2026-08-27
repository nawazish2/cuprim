import AppKit
import CuprimCore
import Foundation
import SwiftUI

extension QuotaFormatting {
    /// Calm semantic meter colors with enough contrast for the compact panel.
    /// Colors interpolate continuously between severity stops instead of
    /// snapping at a hard threshold, so two nearby percentages (e.g. 54%
    /// and 60%) render as nearby hues rather than jumping across a cliff.
    ///
    /// System colors (`.systemBlue` / `.systemOrange` / `.systemRed`) supply
    /// light/dark and increased-contrast variants for free, so both stops are
    /// resolved in the caller's environment and lerped in `Color.Resolved`'s
    /// linear components rather than device RGB.
    static func meterColor(usedFraction: Double?, in environment: EnvironmentValues) -> Color {
        guard let usedFraction else { return .secondary }
        let fraction = Utilization.clamp01(usedFraction)
        let stops: [(position: Double, color: Color)] = [
            (0.0, Color(nsColor: .systemBlue)),
            (0.55, Color(nsColor: .systemBlue)),
            (0.70, Color(nsColor: .systemOrange).opacity(0.70)),
            (0.85, Color(nsColor: .systemOrange).opacity(0.85)),
            (0.95, Color(nsColor: .systemRed)),
            (1.0, Color(nsColor: .systemRed)),
        ]
        for index in 1 ..< stops.count {
            let lower = stops[index - 1]
            let upper = stops[index]
            guard fraction <= upper.position else { continue }
            let span = upper.position - lower.position
            let t = span > 0 ? (fraction - lower.position) / span : 0
            return lower.color.mixed(with: upper.color, amount: t, in: environment)
        }
        return stops.last!.color.resolved(in: environment)
    }
}

private extension Color {
    /// Linear-sRGB blend toward `other`, both resolved in `environment` first
    /// so light/dark/increased-contrast variants are respected before
    /// interpolating. `amount` 0 returns self, 1 returns `other`.
    func mixed(with other: Color, amount: Double, in environment: EnvironmentValues) -> Color {
        let t = Float(Utilization.clamp01(amount))
        let a = resolve(in: environment)
        let b = other.resolve(in: environment)
        return Color(
            .sRGBLinear,
            red: Double(a.red + (b.red - a.red) * t),
            green: Double(a.green + (b.green - a.green) * t),
            blue: Double(a.blue + (b.blue - a.blue) * t),
            opacity: Double(a.opacity + (b.opacity - a.opacity) * t)
        )
    }

    func resolved(in environment: EnvironmentValues) -> Color {
        let r = resolve(in: environment)
        return Color(.sRGBLinear, red: Double(r.red), green: Double(r.green), blue: Double(r.blue), opacity: Double(r.opacity))
    }
}
