import CuprimCore
import SwiftUI

struct ResetLabel: View {
    let date: Date
    let absolute: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            Text(QuotaFormatting.resetLabel(for: date, absolute: absolute, relativeTo: context.date))
        }
    }
}

struct QuotaMeter: View {
    let reading: DashboardReading
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        if let fraction = reading.fraction {
            Capsule()
                .fill(contrast == .increased ? AnyShapeStyle(Surface.meterTrackIncreasedContrast) : AnyShapeStyle(Surface.meterTrack))
                .overlay(alignment: .leading) {
                    GeometryReader { geometry in
                        Capsule().fill(reading.tint).frame(width: geometry.size.width * fraction)
                    }
                }
                .frame(height: 5)
                .accessibilityHidden(true)
        }
    }
}

struct ProviderRow: View {
    let id: ProviderID
    let presentation: ProviderPresentation
    let showUsed: Bool
    let absolute: Bool
    let open: () -> Void

    @State private var hovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var accessibleSummary: String {
        guard let metric = presentation.snapshot?.primaryMetric else { return status ?? "" }
        let reading = DashboardReading(metric: metric, showUsed: showUsed)
        let reset = QuotaFormatting.resetLabel(for: metric.resetsAt, absolute: absolute)
        return [metric.displayLabel, reading.spokenValue, status ?? reset].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    private var status: String? {
        switch presentation {
        case .loading: "Checking…"
        case .signedOut(let kind): kind == .sessionExpired ? "Session expired" : "Sign in"
        case .failed(let kind, nil): kind.userMessage
        case .stale, .failed: "Last saved"
        case .ready(let snapshot): snapshot.metrics.isEmpty ? "Limits unavailable" : nil
        }
    }

    var body: some View {
        Button(action: open) {
            HStack(spacing: 8) {
                ProviderIconView(id: id, size: 23, foreground: id == .claude ? .orange : .primary)
                VStack(alignment: .leading, spacing: 5) {
                    let metric = presentation.snapshot?.primaryMetric
                    HStack {
                        Text(id.displayName).font(.system(size: 13, weight: .semibold))
                        Spacer()
                        if let metric {
                            let reading = DashboardReading(metric: metric, showUsed: showUsed)
                            Text(reading.value)
                                .font(.system(size: 14, weight: .semibold).monospacedDigit())
                        }
                    }
                    if let metric {
                        QuotaMeter(reading: DashboardReading(metric: metric, showUsed: showUsed))
                    }
                    HStack(spacing: 4) {
                        if let metric { Text(metric.displayLabel) }
                        Spacer(minLength: 0)
                        if let status {
                            Text(status)
                        } else if let date = metric?.resetsAt {
                            ResetLabel(date: date, absolute: absolute)
                        }
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.76))
                    .lineLimit(2)
                }
                Image(systemName: "chevron.forward")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(hovered ? .primary : .secondary)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.1), value: hovered)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: GlassChrome.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(ProviderRowStyle())
        .modifier(DashboardFocus(action: open))
        .onHover { hovered = $0 }
        .accessibilityLabel(id.displayName)
        .accessibilityValue(accessibleSummary)
        .accessibilityHint("Show provider details")
    }
}

private struct ProviderRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct MetricRowView: View {
    let reading: DashboardReading
    let absolute: Bool

    var body: some View {
        VStack(spacing: 4) {
            Divider()
            HStack(spacing: 6) {
                Text(reading.metric.displayLabel).font(.system(size: 12, weight: .medium))
                Spacer(minLength: 0)
                if let date = reading.metric.resetsAt {
                    ResetLabel(date: date, absolute: absolute)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.76))
                }
                Text(reading.value).font(.system(size: 13, weight: .semibold).monospacedDigit())
            }
            QuotaMeter(reading: reading)
        }
        .padding(.vertical, 2)
        .accessibilityRepresentation {
            Text([reading.metric.displayLabel, reading.spokenValue,
                  QuotaFormatting.resetLabel(for: reading.metric.resetsAt, absolute: absolute)]
                .filter { !$0.isEmpty }.joined(separator: ", "))
        }
    }
}

struct PrimaryMetricView: View {
    let reading: DashboardReading
    let absolute: Bool
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        VStack(spacing: 6) {
            Text(reading.metric.displayLabel).font(.system(size: 13, weight: .medium))
            if let fraction = reading.fraction {
                ZStack {
                    Circle().stroke(contrast == .increased ? AnyShapeStyle(Surface.meterTrackIncreasedContrast) : AnyShapeStyle(Surface.meterTrack), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: fraction)
                        .stroke(reading.tint, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text(reading.value).font(.system(size: 31, weight: .semibold).monospacedDigit())
                        Text(reading.caption).foregroundStyle(Color.primary.opacity(0.76))
                    }
                }
                .frame(width: 114, height: 114)
                .padding(4)
            }
            HStack(spacing: 5) {
                let other = DashboardReading(metric: reading.metric, showUsed: !reading.showUsed)
                Text(other.fraction == nil ? other.value : "\(other.value) \(other.caption)")
                if let date = reading.metric.resetsAt {
                    Text("·").accessibilityHidden(true)
                    ResetLabel(date: date, absolute: absolute)
                }
            }
            .foregroundStyle(Color.primary.opacity(0.76))
        }
        .font(.system(size: 11))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
