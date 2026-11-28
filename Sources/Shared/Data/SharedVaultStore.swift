import Foundation

public actor SharedVaultStore: VaultStoreProtocol {
    public static let appGroupIdentifier = "group.com.fineprint.shared"
    private static let fileName = "fineprint_scans.json"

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

    public func loadScans() async throws -> [SavedScan] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return []
        }
        let data = try Data(contentsOf: fileURL)
        let scans = try decoder.decode([SavedScan].self, from: data)
        return scans.sorted { $0.createdAt > $1.createdAt }
    }

    public func save(_ scan: SavedScan) async throws {
        var scans = (try? await loadScans()) ?? []
        scans.removeAll { $0.id == scan.id }
        scans.insert(scan, at: 0)
        try writeAtomically(scans)
    }

    public func delete(id: UUID) async throws {
        var scans = (try? await loadScans()) ?? []
        scans.removeAll { $0.id == id }
        try writeAtomically(scans)
    }

    private func writeAtomically(_ scans: [SavedScan]) throws {
        let directory = fileURL.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        let data = try encoder.encode(scans)
        try data.write(to: fileURL, options: .atomic)
    }

    private static func resolveContainerDirectory() -> URL {
        if let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        ) {
            return groupURL
        }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
    }
}
