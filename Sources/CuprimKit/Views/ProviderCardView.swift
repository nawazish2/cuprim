import CuprimCore
import SwiftUI

struct ProviderCardView: View {
    let id: ProviderID
    let presentation: ProviderPresentation
    var snapshot: ProviderSnapshot?
    var showUsedPercent: Bool = true
    var absoluteResets: Bool = false
    var copiedCommand: String?
    var onCopy: (String) -> Void = { _ in }
    var onRefresh: () -> Void = {}
    /// Recent readings for a metric id, oldest first.
    var samples: (String) -> [Double?] = { _ in [] }
    /// Burn-rate forecast for a metric id.
    var projection: (String) -> BurnProjection = { _ in .unknown(.tooFewSamples) }

    @Environment(\.self) private var environment

    private var displaySnapshot: ProviderSnapshot? {
        presentation.snapshot ?? snapshot
    }

    private var resetPresentation: ResetPresentation {
        displaySnapshot?.resetPresentation() ?? ResetPresentation(shared: nil, perMetric: false)
    }

    private var sharedResetDate: Date? {
        resetPresentation.shared
    }

    private var showsPerMetricReset: Bool {
        resetPresentation.perMetric
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            header
            content
        }
        .padding(GlassChrome.cardPad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cuprimGroupedCard()
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(id.displayName)
    }

    private var header: some View {
        HStack(spacing: 8) {
            ProviderIconWell(id: id, size: GlassChrome.providerIconSize)

            Text(id.displayName)
                .font(Typo.providerName)
                .foregroundStyle(.primary)

            if let plan = displaySnapshot?.planName, !plan.isEmpty, showsMeters {
                PlanBadgeView(title: plan)
            }

            Spacer(minLength: 4)
        }
    }

    private var showsMeters: Bool {
        switch presentation {
        case .ready, .stale: return true
        case let .failed(_, lastGood): return lastGood != nil
        default: return false
        }
    }

    @ViewBuilder
    private var content: some View {
        switch presentation {
        case .loading:
            Text("Checking…")
                .font(Typo.metricLabel)
                .foregroundStyle(.secondary)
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
        if snapshot.isExhausted {
            // Distinct glyph (triangle) from the per-metric dot badge below,
            // so "whole provider capped" reads differently from "this one
            // row is high" at a glance.
            HStack(spacing: 4) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(Typo.caption)
                Text("Limit reached")
                    .font(Typo.footnote)
            }
            .foregroundStyle(QuotaFormatting.meterColor(usedFraction: 1.0, in: environment))
        }

        if snapshot.metrics.isEmpty {
            Text("Limit details aren’t available right now.")
                .font(Typo.metricLabel)
                .foregroundStyle(.tertiary)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(snapshot.metrics) { metric in
                    MetricRowView(
                        metric: metric,
                        showUsedPercent: showUsedPercent,
                        absoluteResets: absoluteResets,
                        showReset: showsPerMetricReset,
                        samples: samples(metric.id)
                    )
                }
            }

            // At most one projection line per card — the worst metric's. The
            // formatter returns nil whenever there is nothing honest to say,
            // so an uncertain forecast renders nothing rather than a hedge.
            if let caption = projectionCaption(snapshot) {
                Label(caption, systemImage: "chart.line.uptrend.xyaxis")
                    .font(Typo.footnote)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let date = sharedResetDate {
                Label(QuotaFormatting.resetLabel(for: date, absolute: absoluteResets), systemImage: "arrow.counterclockwise")
                    .font(Typo.footnote)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }

            if let staleCaption {
                Text(staleCaption)
                    .font(Typo.footnote)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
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
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            actionButtons(kind: kind)
        }
    }

    private func failed(_ kind: ProviderFailureKind) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(kind.userMessage)
                .font(Typo.metricLabel)
                .foregroundStyle(.secondary)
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
