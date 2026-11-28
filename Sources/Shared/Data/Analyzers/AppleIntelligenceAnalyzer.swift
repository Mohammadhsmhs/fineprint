import Foundation

#if canImport(FoundationModels)
import FoundationModels

@available(iOS 26.0, *)
@Generable
struct GenerableFinePrintReport {
    @Guide(description: "Risk level: high, medium, or low")
    var riskLevel: String

    @Guide(description: "Plain-English headline under 6 words, e.g. £415/yr Auto-Renewal Trap")
    var headline: String

    @Guide(description: "True yearly cost formatted clearly, e.g. £415.48 / year or None detected")
    var trueAnnualCost: String

    @Guide(description: "Estimated yearly cost rounded to nearest integer GBP")
    var estimatedYearlyGBP: Int

    @Guide(description: "Number of days until first charge, or 0 if immediate or none")
    var daysUntilCharge: Int

    @Guide(description: "1 to 3 short, plain-English bullet points")
    var redFlags: [String]

    @Guide(description: "One simple sentence telling a normal person what to do")
    var summary: String

    @Guide(description: "Optional short verdict on any Black Friday, discount, or teaser deal, or nil if no promo")
    var dealVerdict: String?

    @Guide(description: "Optional best-value plan comparison if multiple plans exist, or nil")
    var bestOption: String?

    func toDomain() -> FinePrintReport {
        let level = RiskLevel(rawValue: riskLevel.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()) ?? .medium
        let cleanHeadline = headline.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCost = trueAnnualCost.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanFlags = redFlags
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return FinePrintReport(
            riskLevel: level,
            headline: cleanHeadline.isEmpty ? "Subscription Check" : cleanHeadline,
            trueAnnualCost: cleanCost.isEmpty ? "None detected" : cleanCost,
            estimatedYearlyGBP: max(0, estimatedYearlyGBP),
            daysUntilCharge: max(0, daysUntilCharge),
            redFlags: cleanFlags.isEmpty ? ["Review billing terms before confirming."] : cleanFlags,
            summary: summary.trimmingCharacters(in: .whitespacesAndNewlines),
            dealVerdict: cleanOptional(dealVerdict),
            bestOption: cleanOptional(bestOption)
        )
    }

    private func cleanOptional(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}
#endif

public struct AppleIntelligenceAnalyzer: TrapAnalyzerProtocol {
    public init() {}

    public func analyze(text: String) async throws -> FinePrintReport {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            guard SystemLanguageModel.default.isAvailable else {
                throw FinePrintError.analyzerUnavailable
            }
            let truncated = String(text.prefix(8000))
            let session = LanguageModelSession(instructions: AnalysisPrompt.systemPrompt)
            let response = try await session.respond(to: truncated, generating: GenerableFinePrintReport.self)
            return response.content.toDomain()
        }
        #endif
        throw FinePrintError.analyzerUnavailable
    }
}
