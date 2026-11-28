import Foundation
import os
import UniformTypeIdentifiers

public enum SharePayload: Sendable {
    case imageData(Data)
    case text(String)
}

@MainActor
public struct ShareInputExtractor {
    public init() {}

    public func extractPayload(from extensionItems: [Any]?) async throws -> SharePayload {
        let items = (extensionItems as? [NSExtensionItem]) ?? []
        let providers = items.flatMap { $0.attachments ?? [] }

        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.propertyList.identifier) {
            if let text = try? await loadPreprocessedPageText(from: provider) {
                return .text(text)
            }
        }

        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
            if let data = try? await loadImageData(from: provider) {
                return .imageData(data)
            }
        }

        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
            if let text = try? await loadPlainText(from: provider) {
                return .text(text)
            }
        }

        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
            if let url = try? await loadURL(from: provider), let text = await Self.fetchWebpageText(from: url) {
                return .text(text)
            }
        }

        let fallbackText = items
            .compactMap { $0.attributedContentText?.string.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
        if !fallbackText.isEmpty {
            return .text(fallbackText)
        }

        throw FinePrintError.unsupportedShareItem
    }

    nonisolated public static func stripHTML(_ html: String) -> String {
        var cleaned = String(html.prefix(120_000))
        let blockedTags = [
            #"(?is)<script[^>]*>.*?</script>"#,
            #"(?is)<style[^>]*>.*?</style>"#,
            #"(?is)<noscript[^>]*>.*?</noscript>"#
        ]
        for pattern in blockedTags {
            cleaned = cleaned.replacingOccurrences(of: pattern, with: " ", options: .regularExpression)
        }
        cleaned = cleaned.replacingOccurrences(of: #"<[^>]+>"#, with: " ", options: .regularExpression)
        cleaned = cleaned
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&pound;", with: "£")
            .replacingOccurrences(of: "&#163;", with: "£")
            .replacingOccurrences(of: "&euro;", with: "€")
        return cleaned
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    nonisolated public static func fetchWebpageText(from url: URL) async -> String? {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            return nil
        }
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 5
        config.timeoutIntervalForResource = 7
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }

        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        guard let (data, _) = try? await session.data(for: request),
              let html = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .ascii) else {
            return nil
        }
        let stripped = await Task.detached(priority: .userInitiated) {
            Self.stripHTML(html)
        }.value
        guard !stripped.isEmpty else { return nil }
        return "Source URL: \(url.absoluteString)\n\(stripped)"
    }

    private func loadWithTimeout<T: Sendable>(
        seconds: Double = 5.0,
        _ register: (@escaping @Sendable (Result<T, Error>) -> Void) -> Void
    ) async throws -> T {
        try await withCheckedThrowingContinuation { continuation in
            let box = OSAllocatedUnfairLock<CheckedContinuation<T, Error>?>(initialState: continuation)
            let finish: @Sendable (Result<T, Error>) -> Void = { result in
                let cont = box.withLock { state in
                    let current = state
                    state = nil
                    return current
                }
                cont?.resume(with: result)
            }
            Task.detached {
                try? await Task.sleep(for: .seconds(seconds))
                finish(.failure(FinePrintError.unsupportedShareItem))
            }
            register(finish)
        }
    }

    private func loadPreprocessedPageText(from provider: NSItemProvider) async throws -> String? {
        let identifier = UTType.propertyList.identifier
        return try await loadWithTimeout { finish in
            provider.loadItem(forTypeIdentifier: identifier, options: nil) { item, error in
                if let error { finish(.failure(error)); return }
                guard let dict = item as? [String: Any],
                      let results = dict[NSExtensionJavaScriptPreprocessingResultsKey] as? [String: Any] else {
                    finish(.success(nil))
                    return
                }
                let pageURL = (results["url"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let urlLine = pageURL.isEmpty ? "" : "Source URL: \(pageURL)"
                let policyLines = ((results["policyLinks"] as? [String]) ?? [])
                    .prefix(3)
                    .map { "Policy URL: \($0)" }
                let title = (results["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let body = (results["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let combined = ([urlLine] + policyLines + [title, body]).filter { !$0.isEmpty }.joined(separator: "\n")
                finish(.success(combined.isEmpty ? nil : combined))
            }
        }
    }

    private func loadImageData(from provider: NSItemProvider) async throws -> Data? {
        let identifier = UTType.image.identifier
        let fileData: Data? = try? await loadWithTimeout { finish in
            provider.loadFileRepresentation(forTypeIdentifier: identifier) { url, error in
                if let url, let data = try? Data(contentsOf: url, options: .mappedIfSafe), !data.isEmpty {
                    finish(.success(data))
                } else if let error {
                    finish(.failure(error))
                } else {
                    finish(.success(nil))
                }
            }
        }
        if let fileData { return fileData }

        return try await loadWithTimeout { finish in
            provider.loadDataRepresentation(forTypeIdentifier: identifier) { data, error in
                if let data, !data.isEmpty { finish(.success(data)) }
                else if let error { finish(.failure(error)) }
                else { finish(.success(nil)) }
            }
        }
    }

    private func loadPlainText(from provider: NSItemProvider) async throws -> String? {
        let identifier = UTType.plainText.identifier
        return try await loadWithTimeout { finish in
            provider.loadItem(forTypeIdentifier: identifier, options: nil) { item, error in
                if let error { finish(.failure(error)); return }
                if let string = item as? String {
                    let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
                    finish(.success(trimmed.isEmpty ? nil : trimmed))
                } else if let data = item as? Data,
                          let decoded = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) {
                    finish(.success(decoded.isEmpty ? nil : decoded))
                } else {
                    finish(.success(nil))
                }
            }
        }
    }

    private func loadURL(from provider: NSItemProvider) async throws -> URL? {
        let identifier = UTType.url.identifier
        return try await loadWithTimeout { finish in
            provider.loadItem(forTypeIdentifier: identifier, options: nil) { item, error in
                if let error { finish(.failure(error)); return }
                if let url = item as? URL { finish(.success(url)) }
                else if let nsurl = item as? NSURL { finish(.success(nsurl as URL)) }
                else if let text = item as? String, let url = URL(string: text) { finish(.success(url)) }
                else { finish(.success(nil)) }
            }
        }
    }
}
