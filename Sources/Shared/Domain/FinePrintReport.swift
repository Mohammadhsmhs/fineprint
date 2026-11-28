import Foundation

public enum RiskLevel: String, Codable, Sendable, Equatable, CaseIterable {
    case high
    case medium
    case low
}

public enum ReputationRating: String, Codable, Sendable, Equatable, CaseIterable {
    case good
    case mixed
    case bad
    case unknown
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
    public let engineName: String?
    public let serviceName: String?
    public let reputationWarning: String?
    public let reputationRating: ReputationRating?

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
        captureTip: String? = nil,
        engineName: String? = nil,
        serviceName: String? = nil,
        reputationWarning: String? = nil,
        reputationRating: ReputationRating? = nil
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
        self.engineName = engineName
        self.serviceName = serviceName
        self.reputationWarning = reputationWarning
        self.reputationRating = reputationRating
    }
}

public enum AnalysisPrompt {
    public static let systemPrompt = """
        You are FinePrint, a consumer-protection analyst. Explain everything in plain, simple everyday English using 2-3 short sentences max per section. Analyze one app's checkout, billing cycles, paywall, promo, or terms text. Spot hidden traps: weekly billing disguised as cheap (weekly × 52, monthly × 12), short trials that auto-renew, annual-billed-monthly 50% early cancellation fees, non-refundable clauses, notice windows, or extra fees. Identify the company/app in serviceName (from Source URL or text), ALWAYS set reputationRating ("good" if users are happy and cancelling is easy, "mixed" if complaints exist, "bad" if scam-like behavior, hidden cancel flows, surprise charges, or users freezing bank cards, "unknown" only if service is unidentifiable), and ALWAYS write 1 blunt sentence in reputationWarning summarizing real user feedback or scam risk. Keep redFlags to 1-2 ultra-short sentences and compare billing cycles in bestOption.
        """

    public struct SampleCase: Identifiable, Sendable {
        public let id: String
        public let title: String
        public let text: String
    }

    public static let samples: [SampleCase] = [
        SampleCase(
            id: "billing-cycles",
            title: "Billing Cycles",
            text: """
            Choose your billing cycle:
            Monthly: £32.99/month, cancel anytime.
            Annual, billed monthly: £21.98/month. Early cancellation fee applies (50% of remaining contract).
            Annual, prepaid: £239.99/year. Save vs monthly.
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
