import Foundation

public struct SavedScan: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    public let createdAt: Date
    public let sourceSnippet: String
    public let report: FinePrintReport

    public init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        sourceSnippet: String,
        report: FinePrintReport
    ) {
        self.id = id
        self.createdAt = createdAt
        self.sourceSnippet = sourceSnippet
        self.report = report
    }
}
