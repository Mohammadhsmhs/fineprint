import Foundation

public enum RiskLevel: String, Codable, Sendable, Equatable, CaseIterable {
    case high
    case medium
    case low
}

public struct FinePrintReport: Codable, Sendable, Equatable {
    public let riskLevel: RiskLevel
    public let headline: String
    public let trueAnnualCost: String
    public let estimatedYearlyGBP: Int
    public let daysUntilCharge: Int
    public let redFlags: [String]
    public let summary: String

    public init(
        riskLevel: RiskLevel,
        headline: String,
        trueAnnualCost: String,
        estimatedYearlyGBP: Int,
        daysUntilCharge: Int,
        redFlags: [String],
        summary: String
    ) {
        self.riskLevel = riskLevel
        self.headline = headline
        self.trueAnnualCost = trueAnnualCost
        self.estimatedYearlyGBP = estimatedYearlyGBP
        self.daysUntilCharge = daysUntilCharge
        self.redFlags = Array(redFlags.prefix(3))
        self.summary = summary
    }
}

public enum AnalysisPrompt {
    public static let systemPrompt = """
        You are FinePrint, a sharp consumer-protection analyst. Analyze the provided paywall, checkout screen, email, or terms text. Spot hidden traps: weekly billing disguised as cheap (calculate exact annual cost: weekly × 52, monthly × 12), short free trials that auto-renew, non-refundable clauses, cancellation notice windows, or junk fees. Be blunt, concrete, and concise.
        """

    public struct SampleCase: Identifiable, Sendable {
        public let id: String
        public let title: String
        public let text: String
    }

    public static let samples: [SampleCase] = [
        SampleCase(
            id: "weekly-trial",
            title: "Sneaky Weekly Paywall (£415/yr)",
            text: "Start your 3-day free trial! Then £7.99/week auto-renews unless cancelled 24 hours before trial ends. Non-refundable once billed."
        ),
        SampleCase(
            id: "gym-notice",
            title: "30-Day Cancellation Lock-In",
            text: "Pro Membership: $29.99/month plus $14.99 platform fee. Minimum 30 days written notice required to cancel. Annual renewal applies automatically."
        ),
        SampleCase(
            id: "clean-pass",
            title: "Fair One-Time Purchase",
            text: "Unlock Lifetime Pro for £12.00 one-time payment. No subscription, no auto-renewal, 14-day full refund guarantee."
        )
    ]
}
