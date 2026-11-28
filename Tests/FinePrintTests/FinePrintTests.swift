import Foundation
import XCTest
@testable import FinePrint

final class FinePrintTests: XCTestCase {
    func testHeuristicAnalyzerDetectsWeeklyTrialTrap() async throws {
        let analyzer = HeuristicTrapAnalyzer()
        let report = try await analyzer.analyze(text: "£7.99/week after 3-day free trial, auto-renews")

        XCTAssertEqual(report.riskLevel, .high)
        XCTAssertEqual(report.estimatedYearlyGBP, 415)
        XCTAssertEqual(report.trueAnnualCost, "£415.48 / year")
        XCTAssertEqual(report.daysUntilCharge, 3)
        XCTAssertGreaterThanOrEqual(report.redFlags.count, 1)
        XCTAssertLessThan(report.headline.split(separator: " ").count, 6)
    }

    func testHeuristicAnalyzerRejectsEmptyInput() async {
        let analyzer = HeuristicTrapAnalyzer()
        do {
            _ = try await analyzer.analyze(text: "   \n ")
            XCTFail("Expected emptyInput error")
        } catch let error as FinePrintError {
            XCTAssertEqual(error, .emptyInput)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testSharedVaultStoreRoundTripAndDelete() async throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FinePrintTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = SharedVaultStore(directoryURL: tempDir)
        let report = FinePrintReport(
            riskLevel: .high,
            headline: "£415/yr Auto-Renewal Trap",
            trueAnnualCost: "£415.48 / year",
            estimatedYearlyGBP: 415,
            daysUntilCharge: 3,
            redFlags: ["Disguised £7.99/wk billing equals £415.48/yr."],
            summary: "Cancel before the 3-day trial ends."
        )
        let scan = SavedScan(
            createdAt: Date(timeIntervalSince1970: 1_764_336_000),
            sourceSnippet: "£7.99/week after 3-day free trial",
            report: report
        )

        try await store.save(scan)
        let loaded = try await store.loadScans()
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first, scan)

        try await store.delete(id: scan.id)
        let afterDelete = try await store.loadScans()
        XCTAssertTrue(afterDelete.isEmpty)
    }

    func testStripHTMLPreservesPaywallTermsForAnalysis() async throws {
        let html = """
        <html><head><style>.price{color:red}</style><script>const x = 1;</script></head>
        <body><h1>Pro Plan</h1><p>Start your 3-day free trial, then &pound;7.99/week auto-renews.</p></body></html>
        """
        let stripped = ShareInputExtractor.stripHTML(html)
        XCTAssertFalse(stripped.contains("const x"))
        XCTAssertFalse(stripped.contains("color:red"))

        let report = try await HeuristicTrapAnalyzer().analyze(text: stripped)
        XCTAssertEqual(report.riskLevel, .high)
        XCTAssertEqual(report.estimatedYearlyGBP, 415)
        XCTAssertEqual(report.daysUntilCharge, 3)
    }

    func testResilientAnalyzerFallsBackWhenPrimaryHangs() async throws {
        struct HangingAnalyzer: TrapAnalyzerProtocol {
            func analyze(text: String) async throws -> FinePrintReport {
                try await Task.sleep(for: .seconds(30))
                throw FinePrintError.analyzerUnavailable
            }
        }

        let resilient = ResilientTrapAnalyzer(
            chain: [HangingAnalyzer(), HeuristicTrapAnalyzer()],
            strategyTimeoutSeconds: 0.25
        )
        let start = Date()
        let report = try await resilient.analyze(text: "£7.99/week after 3-day free trial, auto-renews")
        let elapsed = Date().timeIntervalSince(start)

        XCTAssertLessThan(elapsed, 1.5)
        XCTAssertEqual(report.riskLevel, .high)
        XCTAssertEqual(report.estimatedYearlyGBP, 415)
    }
}
