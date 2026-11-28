import Foundation

#if canImport(FoundationModels)
import FoundationModels

@available(iOS 26.0, *)
@Generable
struct GenerableFinePrintReport {
    @Guide(description: "Risk level: high, medium, or low")
    var riskLevel: String

    @Guide(description: "Plain-English headline under 6 words")
    var headline: String

    @Guide(description: "True yearly cost formatted clearly, e.g. £415.48 / year or Not shown")
    var trueAnnualCost: String

    @Guide(description: "Estimated yearly cost rounded to nearest integer GBP")
    var estimatedYearlyGBP: Int

    @Guide(description: "Number of days until first charge, or 0 if immediate or none")
    var daysUntilCharge: Int

    @Guide(description: "1 to 2 short, plain-English bullet points")
    var redFlags: [String]

    @Guide(description: "One simple sentence telling a normal person what to do")
    var summary: String

    @Guide(description: "Service or company name, or nil")
    var serviceName: String?

    @Guide(description: "User reputation rating: good, mixed, bad, or unknown")
    var reputationRating: String

    @Guide(description: "Blunt one-liner (max 18 words) on real user feedback, cancel friction, or scam risk")
    var reputationWarning: String

    @Guide(description: "Optional short verdict on any promo deal, or nil")
    var dealVerdict: String?

    @Guide(description: "Optional best-value billing cycle comparison, or nil")
    var bestOption: String?

    func toDomain() -> FinePrintReport {
        let level = RiskLevel(rawValue: riskLevel.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()) ?? .medium
        let rep = ReputationRating(rawValue: reputationRating.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()) ?? .unknown
        let cleanHeadline = headline.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCost = trueAnnualCost.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanFlags = redFlags.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        return FinePrintReport(
            riskLevel: level,
            headline: cleanHeadline.isEmpty ? "Subscription Check" : cleanHeadline,
            trueAnnualCost: cleanCost.isEmpty ? "Not shown" : cleanCost,
            estimatedYearlyGBP: max(0, estimatedYearlyGBP),
            daysUntilCharge: max(0, daysUntilCharge),
            redFlags: cleanFlags.isEmpty ? ["Review billing terms before confirming."] : cleanFlags,
            summary: summary.trimmingCharacters(in: .whitespacesAndNewlines),
            dealVerdict: cleanOptional(dealVerdict),
            bestOption: cleanOptional(bestOption),
            engineName: "Apple Intelligence",
            serviceName: cleanOptional(serviceName),
            reputationWarning: cleanOptional(reputationWarning),
            reputationRating: rep
        )
    }

    private func cleanOptional(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }
}
#endif

public struct AppleIntelligenceAnalyzer: TrapAnalyzerProtocol {
    private let enricher: WebsiteContextEnricher

    public init(enricher: WebsiteContextEnricher = WebsiteContextEnricher()) {
        self.enricher = enricher
    }

    public func analyze(text: String) async throws -> FinePrintReport {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            guard SystemLanguageModel.default.isAvailable else {
                throw FinePrintError.analyzerUnavailable
            }
            let enriched = await enricher.enrich(text)
            let session = LanguageModelSession(instructions: AnalysisPrompt.systemPrompt)
            let response = try await session.respond(to: String(enriched.prefix(8000)), generating: GenerableFinePrintReport.self)
            return response.content.toDomain()
        }
        #endif
        throw FinePrintError.analyzerUnavailable
    }
}
