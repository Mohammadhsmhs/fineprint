import Foundation

public struct DetectedPlan: Codable, Sendable, Equatable, Identifiable, Hashable {
    public let id: String
    public let name: String
    public let priceDisplay: String
    public let annualGBP: Int
    public let annualDisplay: String
    public let isBundle: Bool
    public let includedApps: [String]

    public init(
        id: String,
        name: String,
        priceDisplay: String,
        annualGBP: Int,
        annualDisplay: String,
        isBundle: Bool,
        includedApps: [String] = []
    ) {
        self.id = id
        self.name = name
        self.priceDisplay = priceDisplay
        self.annualGBP = annualGBP
        self.annualDisplay = annualDisplay
        self.isBundle = isBundle
        self.includedApps = includedApps
    }
}
