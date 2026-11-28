import Foundation

public struct WebsiteContextEnricher: Sendable {
    private static let policyKeywords = [
        "cancel", "cutoff", "cut-off", "refund", "pause", "notice",
        "auto-renew", "fee", "contract", "terminate", "charge", "renewal"
    ]
    private static let reviewKeywords = [
        "cancel", "charge", "refund", "scam", "support", "freeze", "billing", "subscription"
    ]

    public init() {}

    public func enrich(_ rawText: String) async -> String {
        let lines = rawText.components(separatedBy: .newlines)
        guard let sourceLine = lines.first(where: { $0.hasPrefix("Source URL: ") }),
              let sourceURL = URL(string: String(sourceLine.dropFirst("Source URL: ".count)).trimmingCharacters(in: .whitespacesAndNewlines)),
              let scheme = sourceURL.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            return rawText
        }

        let explicitPolicyURLs = lines
            .filter { $0.hasPrefix("Policy URL: ") }
            .compactMap { URL(string: String($0.dropFirst("Policy URL: ".count)).trimmingCharacters(in: .whitespacesAndNewlines)) }
        let brand = Self.brandTerm(from: sourceURL)

        let extraSections: String = (try? await AsyncTimeout.run(seconds: 3.5) {
            async let policySection = Self.fetchPolicySummary(sourceURL: sourceURL, policyURLs: explicitPolicyURLs)
            async let appReviews = Self.fetchAppStoreReviews(brand: brand)
            async let newsCoverage = Self.fetchNewsHeadlines(brand: brand)

            let parts = await [policySection, appReviews, newsCoverage].compactMap { $0 }
            return parts.joined(separator: "\n\n")
        }) ?? ""

        guard !extraSections.isEmpty else { return rawText }
        return "[CHECKOUT PAGE]\n\(rawText)\n\n\(extraSections)"
    }

    public static func brandTerm(from url: URL) -> String {
        guard var host = url.host?.lowercased() else { return "" }
        if host.hasPrefix("www.") { host = String(host.dropFirst(4)) }
        let parts = host.split(separator: ".")
        guard let first = parts.first else { return host }
        return String(first).replacingOccurrences(of: "-", with: " ")
    }

    public static func extractPolicySentences(from text: String) -> String {
        let sentences = text.components(separatedBy: CharacterSet(charactersIn: ".!?\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { sentence in
                let low = sentence.lowercased()
                return sentence.count >= 20 && sentence.count <= 240
                    && policyKeywords.contains(where: { low.contains($0) })
            }
        return Array(sentences.prefix(5)).joined(separator: ". ")
    }

    private static func fetchPolicySummary(sourceURL: URL, policyURLs: [URL]) async -> String? {
        var candidates = Array(policyURLs.prefix(2))
        if candidates.isEmpty, var comps = URLComponents(url: sourceURL, resolvingAgainstBaseURL: false) {
            comps.query = nil; comps.fragment = nil
            for path in ["/terms", "/terms-and-conditions", "/faq"] {
                comps.path = path
                if let url = comps.url { candidates.append(url) }
            }
        }
        var excerpts: [String] = []
        for url in candidates.prefix(2) {
            if let text = await ShareInputExtractor.fetchWebpageText(from: url) {
                let policy = extractPolicySentences(from: text)
                if !policy.isEmpty { excerpts.append(policy) }
            }
        }
        guard !excerpts.isEmpty else { return nil }
        return "[WEBSITE CANCELLATION POLICY]\n" + excerpts.joined(separator: " ")
    }

    private static func fetchAppStoreReviews(brand: String) async -> String? {
        guard !brand.isEmpty,
              let q = brand.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let searchURL = URL(string: "https://itunes.apple.com/search?term=\(q)&country=gb&entity=software&limit=1"),
              let searchData = await fetchData(from: searchURL),
              let json = try? JSONSerialization.jsonObject(with: searchData) as? [String: Any],
              let results = json["results"] as? [[String: Any]],
              let app = results.first,
              let trackID = app["trackId"] as? Int else { return nil }

        let rating = app["averageUserRating"] as? Double ?? 0
        let count = app["userRatingCount"] as? Int ?? 0
        guard count > 0,
              let revURL = URL(string: "https://itunes.apple.com/gb/rss/customerreviews/id=\(trackID)/sortBy=mostRecent/json"),
              let revData = await fetchData(from: revURL),
              let revJSON = try? JSONSerialization.jsonObject(with: revData) as? [String: Any],
              let feed = revJSON["feed"] as? [String: Any],
              let entries = feed["entry"] as? [[String: Any]] else {
            return count > 0 ? "[LIVE USER REVIEWS]\nApp Store rating: \(String(format: "%.1f", rating))/5 (\(count) ratings)." : nil
        }

        let snippets = entries.compactMap { entry -> String? in
            guard let content = entry["content"] as? [String: Any],
                  let label = content["label"] as? String else { return nil }
            let low = label.lowercased()
            return reviewKeywords.contains(where: { low.contains($0) }) ? String(label.prefix(180)) : nil
        }.prefix(3)

        let header = "App Store rating: \(String(format: "%.1f", rating))/5 (\(count) ratings)."
        let body = snippets.isEmpty ? "" : " Recent review excerpts: " + snippets.joined(separator: " | ")
        return "[LIVE USER REVIEWS]\n\(header)\(body)"
    }

    private static func fetchNewsHeadlines(brand: String) async -> String? {
        guard !brand.isEmpty,
              let q = "\(brand) cancel OR refund OR complaints OR scam".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://news.google.com/rss/search?q=\(q)&hl=en-GB&gl=GB&ceid=GB:en"),
              let data = await fetchData(from: url),
              let xml = String(data: data, encoding: .utf8),
              let regex = try? NSRegularExpression(pattern: #"<title>(.*?)</title>"#) else { return nil }

        let titles = regex.matches(in: xml, range: NSRange(xml.startIndex..., in: xml))
            .dropFirst()
            .prefix(3)
            .compactMap { match -> String? in
                guard let r = Range(match.range(at: 1), in: xml) else { return nil }
                return String(xml[r]).replacingOccurrences(of: "&amp;", with: "&")
            }
        guard !titles.isEmpty else { return nil }
        return "[PUBLIC CONSUMER COVERAGE]\n" + titles.joined(separator: " | ")
    }

    private static func fetchData(from url: URL) async -> Data? {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 2.5
        config.timeoutIntervalForResource = 3.0
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }
        var req = URLRequest(url: url)
        req.timeoutInterval = 2.5
        return try? await session.data(for: req).0
    }
}
