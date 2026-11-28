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

    func testHeuristicAnalyzerEvaluatesBlackFridayDealAndBestPlan() async throws {
        let promoText = "Black Friday 50% off! Monthly £14.99/month or Annual £59.99/year (was £119.99/year). Auto-renews at standard rate."
        let report = try await HeuristicTrapAnalyzer().analyze(text: promoText)

        XCTAssertNotNil(report.bestOption)
        XCTAssertTrue(report.bestOption?.contains("Annual") == true)
        XCTAssertTrue(report.bestOption?.contains("£120/yr") == true)
        XCTAssertNotNil(report.dealVerdict)
        XCTAssertEqual(report.estimatedYearlyGBP, 60)
    }

    func testFinePrintReportDecodesLegacyJSONWithoutDealFields() throws {
        let legacyJSON = """
        {
          "riskLevel": "high",
          "headline": "£415/yr Auto-Renewal Trap",
          "trueAnnualCost": "£415.48 / year",
          "estimatedYearlyGBP": 415,
          "daysUntilCharge": 3,
          "redFlags": ["Auto-renews weekly"],
          "summary": "Cancel early."
        }
        """
        let data = try XCTUnwrap(legacyJSON.data(using: .utf8))
        let decoded = try JSONDecoder().decode(FinePrintReport.self, from: data)
        XCTAssertEqual(decoded.riskLevel, .high)
        XCTAssertNil(decoded.dealVerdict)
        XCTAssertNil(decoded.bestOption)
    }

    func testHeuristicAnalyzerComparesSingleAppBillingCycles() async throws {
        let cyclesSample = try XCTUnwrap(AnalysisPrompt.samples.first { $0.id == "billing-cycles" }?.text)
        let report = try await HeuristicTrapAnalyzer().analyze(text: cyclesSample)

        XCTAssertEqual(report.riskLevel, .high)
        XCTAssertEqual(report.estimatedYearlyGBP, 240)
        XCTAssertTrue(report.bestOption?.contains("Annual") == true)
        XCTAssertTrue(report.bestOption?.contains("£156/yr") == true)
        XCTAssertTrue(report.redFlags.contains { $0.contains("12-month lock-in") })
    }

    func testHeuristicAnalyzerGuidesUserOnMultiAppCatalogPage() async throws {
        let catalogPage = """
        Plan A: £56.98/month
        Plan B: £21.98/month
        Plan C: £19.97/month
        Plan D: £11.98/month
        Plan E: £9.99/month
        """
        let report = try await HeuristicTrapAnalyzer().analyze(text: catalogPage)
        XCTAssertEqual(report.headline, "Pick One App First")
        XCTAssertEqual(report.trueAnnualCost, "Too many plans on page")
        XCTAssertNotNil(report.captureTip)
    }

    func testHeuristicAnalyzerGuidesUserWhenNoPricingTermsFound() async throws {
        let marketingPage = "Welcome to Creative Cloud. Explore tools for photography, design, video, and illustration. Learn more."
        let report = try await HeuristicTrapAnalyzer().analyze(text: marketingPage)

        XCTAssertEqual(report.headline, "No Checkout Terms Found")
        XCTAssertEqual(report.trueAnnualCost, "Not shown on page")
        XCTAssertNotNil(report.captureTip)

        let fairOffer = "Unlock Lifetime Pro for £12.00 one-time payment. No subscription, no auto-renewal."
        let fairReport = try await HeuristicTrapAnalyzer().analyze(text: fairOffer)
        XCTAssertEqual(fairReport.riskLevel, .low)
        XCTAssertNil(fairReport.captureTip)
    }

    func testGeminiFlashResponseDecoding() throws {
        let payload = """
        {
          "candidates": [{
            "content": {
              "parts": [{
                "text": "```json\\n{\\"riskLevel\\":\\"high\\",\\"headline\\":\\"£264/yr Lock-In Trap\\",\\"trueAnnualCost\\":\\"£263.76 / year\\",\\"estimatedYearlyGBP\\":263.8,\\"daysUntilCharge\\":0,\\"redFlags\\":[\\"50% early cancellation fee\\"],\\"summary\\":\\"Prepay annually to save.\\",\\"dealVerdict\\":null,\\"bestOption\\":\\"Annual prepaid saves £156/yr\\",\\"captureTip\\":null,\\"serviceName\\":\\"Simmer Eats\\",\\"reputationWarning\\":\\"Users report hard-to-find cancel flows and having to freeze cards.\\",\\"reputationRating\\":\\"bad\\"}\\n```"
              }]
            }
          }]
        }
        """
        let data = try XCTUnwrap(payload.data(using: .utf8))
        let report = try GeminiFlashAnalyzer.decodeReport(from: data)

        XCTAssertEqual(report.riskLevel, .high)
        XCTAssertEqual(report.estimatedYearlyGBP, 264)
        XCTAssertEqual(report.bestOption, "Annual prepaid saves £156/yr")
        XCTAssertNil(report.dealVerdict)
        XCTAssertNil(report.captureTip)
        XCTAssertEqual(report.serviceName, "Simmer Eats")
        XCTAssertEqual(report.reputationWarning, "Users report hard-to-find cancel flows and having to freeze cards.")
        XCTAssertEqual(report.reputationRating, .bad)
        XCTAssertEqual(report.engineName, "Gemini Flash")
    }

    func testHeuristicAnalyzerAvoidsSameCadenceRepetition() async throws {
        let twoMonthlyPlans = "Monthly cancel anytime £32.99/month or Annual billed monthly £21.98/month."
        let report = try await HeuristicTrapAnalyzer().analyze(text: twoMonthlyPlans)

        XCTAssertEqual(report.estimatedYearlyGBP, 264)
        XCTAssertNotNil(report.bestOption)
        XCTAssertFalse(report.bestOption?.contains("Pick Monthly") == true)
        XCTAssertTrue(report.bestOption?.contains("Cheaper option") == true)
    }

    func testTrackedSubscriptionMonthlyAndYearlyMath() {
        let weekly = TrackedSubscription(name: "Meal Box", priceGBP: 10.0, billingCycle: .weekly)
        XCTAssertEqual(weekly.yearlyCostGBP, 520.0, accuracy: 0.01)
        XCTAssertEqual(weekly.monthlyCostGBP, 520.0 / 12.0, accuracy: 0.01)

        let annual = TrackedSubscription(name: "Cloud Storage", priceGBP: 120.0, billingCycle: .yearly)
        XCTAssertEqual(annual.yearlyCostGBP, 120.0, accuracy: 0.01)
        XCTAssertEqual(annual.monthlyCostGBP, 10.0, accuracy: 0.01)
    }

    func testSharedSubscriptionStoreRoundTripAndDelete() async throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FinePrintSubs-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = SharedSubscriptionStore(directoryURL: tempDir)
        let sub = TrackedSubscription(
            name: "Music Pro",
            priceGBP: 10.99,
            billingCycle: .monthly,
            nextBillingDate: Date(timeIntervalSince1970: 1_765_000_000),
            createdAt: Date(timeIntervalSince1970: 1_764_336_000)
        )

        try await store.save(sub)
        let loaded = try await store.loadSubscriptions()
        XCTAssertEqual(loaded, [sub])

        try await store.delete(id: sub.id)
        let afterDelete = try await store.loadSubscriptions()
        XCTAssertTrue(afterDelete.isEmpty)
    }

    func testWebsiteContextEnricherExtractsPolicySentencesAndBrand() throws {
        let url = try XCTUnwrap(URL(string: "https://www.example-mealbox.co.uk/plans"))
        XCTAssertEqual(WebsiteContextEnricher.brandTerm(from: url), "example mealbox")

        let pageText = "Welcome to our site. You must cancel before Wednesday 11pm cutoff to avoid being charged for next week. Our delivery boxes are recyclable."
        let extracted = WebsiteContextEnricher.extractPolicySentences(from: pageText)
        XCTAssertTrue(extracted.contains("Wednesday 11pm cutoff"))
        XCTAssertFalse(extracted.contains("recyclable"))
    }
}
