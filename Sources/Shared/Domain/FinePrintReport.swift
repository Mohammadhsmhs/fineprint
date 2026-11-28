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
    public let dealVerdict: String?
    public let bestOption: String?
    public let captureTip: String?

    public init(
        riskLevel: RiskLevel,
        headline: String,
        trueAnnualCost: String,
        estimatedYearlyGBP: Int,
        daysUntilCharge: Int,
        redFlags: [String],
        summary: String,
        dealVerdict: String? = nil,
        bestOption: String? = nil,
        captureTip: String? = nil
    ) {
        self.riskLevel = riskLevel
        self.headline = headline
        self.trueAnnualCost = trueAnnualCost
        self.estimatedYearlyGBP = estimatedYearlyGBP
        self.daysUntilCharge = daysUntilCharge
        self.redFlags = Array(redFlags.prefix(3))
        self.summary = summary
        self.dealVerdict = dealVerdict
        self.bestOption = bestOption
        self.captureTip = captureTip
    }
}

public enum AnalysisPrompt {
    public static let systemPrompt = """
        You are FinePrint, a consumer-protection analyst. Explain everything in plain, simple everyday English. Analyze the paywall, promo, email, or terms text. Spot hidden traps: weekly billing disguised as cheap (weekly × 52, monthly × 12), short trials that auto-renew, annual-billed-monthly early cancellation fees, non-refundable clauses, notice windows, or extra fees. Also judge Black Friday or promo price cuts (real savings vs teaser intro rates that jump later). When [USER SELECTED APPS] or [BEST VALUE MATH] context is provided, always name the selected app(s) in the headline and compare standalone vs bundle pricing in bestOption.
        """

    public struct SampleCase: Identifiable, Sendable {
        public let id: String
        public let title: String
        public let text: String
    }

    public static let samples: [SampleCase] = [
        SampleCase(
            id: "adobe-plans",
            title: "Adobe Plans",
            text: """
            Adobe Creative Cloud Plans
            Creative Cloud Pro: £56.98/month. Annual, billed monthly. Early cancellation fee applies (50% of remaining contract).
            Photography Plan: £19.97/month. Includes Photoshop & Lightroom. Annual, billed monthly.
            Photoshop: £21.98/month. Annual, billed monthly.
            Lightroom: £11.98/month. Annual, billed monthly.
            Premiere Pro: £21.98/month. Annual, billed monthly.
            After Effects: £21.98/month. Annual, billed monthly.
            """
        ),
        SampleCase(
            id: "weekly-trial",
            title: "Weekly Trap",
            text: "Start your 3-day free trial! Then £7.99/week auto-renews unless cancelled 24 hours before trial ends. Non-refundable once billed."
        ),
        SampleCase(
            id: "black-friday",
            title: "Black Friday Deal",
            text: "Black Friday 50% off! Monthly £14.99/month or Annual £59.99/year (was £119.99/year). Auto-renews at standard rate."
        ),
        SampleCase(
            id: "clean-pass",
            title: "Fair Price",
            text: "Unlock Lifetime Pro for £12.00 one-time payment. No subscription, no auto-renewal, 14-day full refund guarantee."
        )
    ]
}
