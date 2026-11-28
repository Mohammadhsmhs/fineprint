import Foundation

public protocol TrapAnalyzerProtocol: Sendable {
    func analyze(text: String) async throws -> FinePrintReport
}

public protocol VaultStoreProtocol: Sendable {
    func loadScans() async throws -> [SavedScan]
    func save(_ scan: SavedScan) async throws
    func delete(id: UUID) async throws
}

public protocol ReminderSchedulerProtocol: Sendable {
    func scheduleCancelReminder(for report: FinePrintReport) async throws -> Date
}

public protocol ImageTextExtractorProtocol: Sendable {
    func extractText(from imageData: Data) async throws -> String
}

public protocol SubscriptionStoreProtocol: Sendable {
    func loadSubscriptions() async throws -> [TrackedSubscription]
    func save(_ subscription: TrackedSubscription) async throws
    func delete(id: UUID) async throws
}
