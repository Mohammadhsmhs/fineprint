import Foundation

public enum BillingCycle: String, Codable, Sendable, CaseIterable, Identifiable {
    case weekly
    case monthly
    case quarterly
    case yearly

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        case .quarterly: return "Quarterly"
        case .yearly: return "Yearly"
        }
    }

    public var shortUnit: String {
        switch self {
        case .weekly: return "wk"
        case .monthly: return "mo"
        case .quarterly: return "qtr"
        case .yearly: return "yr"
        }
    }

    public var annualMultiplier: Double {
        switch self {
        case .weekly: return 52
        case .monthly: return 12
        case .quarterly: return 4
        case .yearly: return 1
        }
    }
}

public struct TrackedSubscription: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    public var name: String
    public var priceGBP: Double
    public var billingCycle: BillingCycle
    public var nextBillingDate: Date
    public var notes: String
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        priceGBP: Double,
        billingCycle: BillingCycle,
        nextBillingDate: Date = Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date(),
        notes: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.priceGBP = max(0, priceGBP)
        self.billingCycle = billingCycle
        self.nextBillingDate = nextBillingDate
        self.notes = notes
        self.createdAt = createdAt
    }

    public var yearlyCostGBP: Double { priceGBP * billingCycle.annualMultiplier }
    public var monthlyCostGBP: Double { yearlyCostGBP / 12.0 }

    public var daysUntilRenewal: Int {
        let startToday = Calendar.current.startOfDay(for: Date())
        let startTarget = Calendar.current.startOfDay(for: nextBillingDate)
        return max(0, Calendar.current.dateComponents([.day], from: startToday, to: startTarget).day ?? 0)
    }

    public static func canonicalName(for report: FinePrintReport) -> String {
        let cleanName = report.serviceName?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (cleanName?.isEmpty == false) ? cleanName! : report.headline
    }

    public func matches(report: FinePrintReport) -> Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
            .localizedCaseInsensitiveCompare(Self.canonicalName(for: report)) == .orderedSame
    }

    public static func from(report: FinePrintReport) -> TrackedSubscription {
        let name = canonicalName(for: report)
        let monthlyEstimate = Double(report.estimatedYearlyGBP) / 12.0
        let days = report.daysUntilCharge > 0 ? report.daysUntilCharge : 30
        let nextDate = Calendar.current.date(byAdding: .day, value: days, to: Date()) ?? Date()
        return TrackedSubscription(
            name: name,
            priceGBP: (monthlyEstimate * 100).rounded() / 100,
            billingCycle: .monthly,
            nextBillingDate: nextDate,
            notes: report.summary
        )
    }
}
