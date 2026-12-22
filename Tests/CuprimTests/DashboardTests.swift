import XCTest
import CuprimCore
@testable import CuprimKit

final class DashboardTests: XCTestCase {
    func testOverviewFitsVisibleRowsAndLeavesRoomForDetail() {
        XCTAssertEqual(GlassChrome.panelHeight(rows: 2, expanded: false), 254)
        XCTAssertEqual(GlassChrome.panelHeight(rows: 3, expanded: false), 319)
        XCTAssertEqual(GlassChrome.panelHeight(rows: 4, expanded: false), 384)
        XCTAssertEqual(GlassChrome.panelHeight(rows: 2, expanded: true), 420)
    }

    func testPrimaryPrefersTotalThenFirstMeasuredWindow() {
        let auto = Metric(id: "auto", label: "Auto", usedFraction: 0.5)
        let total = Metric(id: "total", label: "Total", usedFraction: 0.2)
        var snapshot = ProviderSnapshot.empty(.cursor, status: .ok)
        XCTAssertNil(snapshot.primaryMetric)
        snapshot.metrics = [Metric(id: "api", label: "API"), auto]
        XCTAssertEqual(snapshot.primaryMetric?.id, "auto")
        snapshot.metrics.append(total)
        XCTAssertEqual(snapshot.primaryMetric?.id, "total")
    }

    func testMeterFollowsModeAndWarningFollowsUsage() throws {
        let metric = Metric(id: "session", label: "Session", usedFraction: 0.85)
        let used = DashboardReading(metric: metric, showUsed: true)
        let remaining = DashboardReading(metric: metric, showUsed: false)
        XCTAssertEqual(used.value, "85%")
        XCTAssertEqual(remaining.value, "15%")
        XCTAssertEqual(try XCTUnwrap(remaining.fraction), 0.15, accuracy: 0.001)
        XCTAssertEqual(used.spokenValue, "85% used")
        XCTAssertEqual(remaining.spokenValue, "15% remaining")
        XCTAssertEqual(used.tint, .orange)
        XCTAssertEqual(remaining.tint, used.tint)
    }

    func testUnlimitedDoesNotInventAPercentage() {
        let metric = Metric(id: "total", label: "Total", detail: "Unlimited")
        for mode in [true, false] {
            let reading = DashboardReading(metric: metric, showUsed: mode)
            XCTAssertEqual(reading.spokenValue, "Unlimited")
            XCTAssertNil(reading.fraction)
            XCTAssertEqual(reading.value, "Unlimited")
        }
    }

    func testShortcutsRespectEnabledProviders() {
        XCTAssertEqual(ProviderTab.shortcut("0") { _ in false }, .overview)
        XCTAssertNil(ProviderTab.shortcut("1") { $0 != .claude })
        XCTAssertEqual(ProviderTab.shortcut("4") { _ in true }, .provider(.grok))
        XCTAssertEqual(ProviderTab.shortcut("5") { _ in true }, .provider(.antigravity))
        XCTAssertNil(ProviderTab.shortcut("6") { _ in true })
    }
}
