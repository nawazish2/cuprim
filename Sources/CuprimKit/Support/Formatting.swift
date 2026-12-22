import CuprimCore
import SwiftUI

extension ProviderSnapshot {
    var primaryMetric: Metric? {
        metrics.first { $0.kind == .total } ?? metrics.first { $0.usedFraction != nil } ?? metrics.first
    }
}

struct DashboardReading {
    let metric: Metric
    let showUsed: Bool

    var fraction: Double? {
        metric.usedFraction.map { showUsed ? Utilization.clamp01($0) : 1 - Utilization.clamp01($0) }
    }

    var tint: Color {
        (metric.usedFraction ?? 0) >= 0.8 ? .orange : .blue
    }

    var value: String {
        guard let used = metric.usedFraction else { return metric.detail ?? "—" }
        return showUsed ? QuotaFormatting.usedPercentLabel(usedFraction: used)
            : QuotaFormatting.remainingLabel(usedFraction: used)
    }

    var spokenValue: String {
        fraction == nil ? value : "\(value) \(caption)"
    }

    var caption: String { showUsed ? "used" : "remaining" }
}
