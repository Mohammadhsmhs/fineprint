import Foundation

public actor SharedSubscriptionStore: SubscriptionStoreProtocol {
    private static let fileName = "fineprint_subscriptions.json"

    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(directoryURL: URL? = nil) {
        let baseDirectory = directoryURL ?? Self.resolveContainerDirectory()
        self.fileURL = baseDirectory.appendingPathComponent(Self.fileName, isDirectory: false)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    public func loadSubscriptions() async throws -> [TrackedSubscription] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        let data = try Data(contentsOf: fileURL)
        let items = try decoder.decode([TrackedSubscription].self, from: data)
        return items.sorted { $0.nextBillingDate < $1.nextBillingDate }
    }

    public func save(_ subscription: TrackedSubscription) async throws {
        var items = (try? await loadSubscriptions()) ?? []
        items.removeAll { $0.id == subscription.id }
        items.append(subscription)
        try writeAtomically(items)
    }

    public func delete(id: UUID) async throws {
        var items = (try? await loadSubscriptions()) ?? []
        items.removeAll { $0.id == id }
        try writeAtomically(items)
    }

    private func writeAtomically(_ items: [TrackedSubscription]) throws {
        let directory = fileURL.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        let data = try encoder.encode(items)
        try data.write(to: fileURL, options: .atomic)
    }

    private static func resolveContainerDirectory() -> URL {
        if let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: SharedVaultStore.appGroupIdentifier
        ) {
            return groupURL
        }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
    }
}
