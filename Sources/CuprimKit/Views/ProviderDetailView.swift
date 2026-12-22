import CuprimCore
import SwiftUI

struct ProviderDetailView: View {
    let id: ProviderID
    let presentation: ProviderPresentation
    var showUsedPercent: Bool = true
    var absoluteResets: Bool = false
    var copiedCommand: String?
    var onCopy: (String) -> Void = { _ in }
    var onRefresh: () -> Void = {}
    /// Recent readings for a metric id, oldest first.
    var samples: (String) -> [Double?] = { _ in [] }
    /// Burn-rate forecast for a metric id.
    var projection: (String) -> BurnProjection = { _ in .unknown(.tooFewSamples) }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            content
        }
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var content: some View {
        switch presentation {
        case .loading:
            Text("Checking…")
                .font(Typo.metricLabel)
                .foregroundStyle(Color.primary.opacity(0.76))
        case let .ready(snapshot):
            meters(snapshot, staleCaption: nil)
        case let .stale(snapshot, failure):
            meters(snapshot, staleCaption: staleCaption(failure: failure, fetchedAt: snapshot.fetchedAt))
        case let .signedOut(kind):
            signedOut(kind)
        case let .failed(kind, lastGood):
            if let lastGood {
                meters(lastGood, staleCaption: kind.userMessage)
            } else {
                failed(kind)
            }
        }
    }

    @ViewBuilder
    private func meters(_ snapshot: ProviderSnapshot, staleCaption: String?) -> some View {
        if let staleCaption {
            Text(staleCaption).font(Typo.footnote).foregroundStyle(Color.primary.opacity(0.76))
        }
        if snapshot.isExhausted {
            Label("Limit reached", systemImage: "exclamationmark.triangle.fill")
                .font(Typo.footnote)
                .foregroundStyle(.orange)
        }
        if let primary = snapshot.primaryMetric {
            PrimaryMetricView(
                reading: DashboardReading(metric: primary, showUsed: showUsedPercent),
                absolute: absoluteResets
            )
            ForEach(snapshot.metrics.filter { $0.id != primary.id }) { metric in
                MetricRowView(
                    reading: DashboardReading(metric: metric, showUsed: showUsedPercent),
                    absolute: absoluteResets
                )
            }
            if let caption = projectionCaption(snapshot) {
                Label(caption, systemImage: "chart.line.uptrend.xyaxis")
                    .font(Typo.footnote)
                    .foregroundStyle(Color.primary.opacity(0.76))
            }
            if let plan = snapshot.planName, !plan.isEmpty {
                PlanBadgeView(title: plan)
            }
            if snapshot.metrics.contains(where: { samples($0.id).count > 1 }) {
                Divider().padding(.top, 4)
            }
            ForEach(snapshot.metrics) { metric in
                let history = samples(metric.id)
                if history.count > 1, history.contains(where: { $0 != nil }) {
                    HStack {
                        Text("\(metric.displayLabel) used").font(Typo.footnote).foregroundStyle(Color.primary.opacity(0.76))
                        SparklineView(values: history, tint: DashboardReading(metric: metric, showUsed: true).tint)
                    }
                }
            }
        } else {
            Text("Limit details aren’t available right now.")
                .font(Typo.metricLabel)
                .foregroundStyle(Color.primary.opacity(0.76))
        }
    }

    /// The metric closest to its cap is the one worth commenting on.
    private func projectionCaption(_ snapshot: ProviderSnapshot) -> String? {
        let ranked = snapshot.metrics.sorted {
            ($0.usedFraction ?? -1) > ($1.usedFraction ?? -1)
        }
        for metric in ranked {
            if let caption = BurnProjectionFormatting.caption(for: projection(metric.id)) {
                return caption
            }
        }
        return nil
    }

    private func signedOut(_ kind: ProviderFailureKind) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(kind == .sessionExpired ? "Session expired. Sign in again." : ProviderLoginAction.hint(for: id))
                .font(Typo.metricLabel)
                .foregroundStyle(Color.primary.opacity(0.76))
                .fixedSize(horizontal: false, vertical: true)
            actionButtons(kind: kind)
        }
    }

    private func failed(_ kind: ProviderFailureKind) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(kind.userMessage)
                .font(Typo.metricLabel)
                .foregroundStyle(Color.primary.opacity(0.76))
            actionButtons(kind: kind)
        }
    }

    private func actionButtons(kind: ProviderFailureKind) -> some View {
        HStack(spacing: 8) {
            let action = ProviderLoginAction.primary(for: id)
            switch action {
            case let .copyCommand(command):
                Button(copiedCommand == command ? "Copied" : action.title) {
                    onCopy(command)
                    action.perform()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            case .openApp:
                Button(action.title) { action.perform() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            case .refresh:
                EmptyView()
            }

            if kind.isTransient || kind == .malformedResponse {
                Button("Refresh", action: onRefresh)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
    }

    private func staleCaption(failure: ProviderFailureKind?, fetchedAt: Date) -> String {
        let age = QuotaFormatting.updatedLabel(for: fetchedAt) ?? "earlier"
        if let failure, failure.isTransient {
            return "\(failure.userMessage). Last saved \(age)."
        }
        return "Last saved \(age)."
    }
}
