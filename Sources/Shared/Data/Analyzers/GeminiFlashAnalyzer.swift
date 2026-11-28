import Foundation

private struct GeminiReportDTO: Decodable {
    let riskLevel: String
    let headline: String
    let trueAnnualCost: String
    let estimatedYearlyGBP: Int
    let daysUntilCharge: Int
    let redFlags: [String]
    let summary: String
    let dealVerdict: String?
    let bestOption: String?
    let captureTip: String?
    let serviceName: String?
    let reputationWarning: String?
    let reputationRating: String?

    enum CodingKeys: String, CodingKey {
        case riskLevel, headline, trueAnnualCost, estimatedYearlyGBP, daysUntilCharge
        case redFlags, summary, dealVerdict, bestOption, captureTip, serviceName, reputationWarning, reputationRating
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        riskLevel = try c.decode(String.self, forKey: .riskLevel)
        headline = try c.decode(String.self, forKey: .headline)
        trueAnnualCost = try c.decode(String.self, forKey: .trueAnnualCost)
        estimatedYearlyGBP = Self.decodeRoundedInt(from: c, forKey: .estimatedYearlyGBP)
        daysUntilCharge = Self.decodeRoundedInt(from: c, forKey: .daysUntilCharge)
        redFlags = try c.decodeIfPresent([String].self, forKey: .redFlags) ?? []
        summary = try c.decode(String.self, forKey: .summary)
        dealVerdict = try c.decodeIfPresent(String.self, forKey: .dealVerdict)
        bestOption = try c.decodeIfPresent(String.self, forKey: .bestOption)
        captureTip = try c.decodeIfPresent(String.self, forKey: .captureTip)
        serviceName = try c.decodeIfPresent(String.self, forKey: .serviceName)
        reputationWarning = try c.decodeIfPresent(String.self, forKey: .reputationWarning)
        reputationRating = try c.decodeIfPresent(String.self, forKey: .reputationRating)
    }

    func toDomain(engineName: String) -> FinePrintReport {
        let normalized = riskLevel.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let repRating = reputationRating.flatMap {
            ReputationRating(rawValue: $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
        }
        return FinePrintReport(
            riskLevel: RiskLevel(rawValue: normalized) ?? .medium,
            headline: headline.trimmingCharacters(in: .whitespacesAndNewlines),
            trueAnnualCost: trueAnnualCost.trimmingCharacters(in: .whitespacesAndNewlines),
            estimatedYearlyGBP: max(0, estimatedYearlyGBP),
            daysUntilCharge: max(0, daysUntilCharge),
            redFlags: redFlags.isEmpty ? ["Review recurring billing terms carefully."] : redFlags,
            summary: summary.trimmingCharacters(in: .whitespacesAndNewlines),
            dealVerdict: Self.clean(dealVerdict),
            bestOption: Self.clean(bestOption),
            captureTip: Self.clean(captureTip),
            engineName: engineName,
            serviceName: Self.clean(serviceName),
            reputationWarning: Self.clean(reputationWarning),
            reputationRating: repRating
        )
    }

    private static func decodeRoundedInt(from container: KeyedDecodingContainer<CodingKeys>, forKey key: CodingKeys) -> Int {
        if let intVal = try? container.decode(Int.self, forKey: key) { return intVal }
        if let doubleVal = try? container.decode(Double.self, forKey: key) { return Int(doubleVal.rounded()) }
        return 0
    }

    private static func clean(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }
}

private struct GeminiResponseEnvelope: Decodable {
    struct Candidate: Decodable {
        struct Content: Decodable {
            struct Part: Decodable { let text: String? }
            let parts: [Part]
        }
        let content: Content
    }
    let candidates: [Candidate]
}

public struct GeminiFlashAnalyzer: TrapAnalyzerProtocol {
    private let session: URLSession
    private let enricher: WebsiteContextEnricher

    public init(session: URLSession = .shared, enricher: WebsiteContextEnricher = WebsiteContextEnricher()) {
        self.session = session
        self.enricher = enricher
    }

    public func analyze(text: String) async throws -> FinePrintReport {
        guard let apiKey = SecretsLoader.geminiAPIKey() else { throw FinePrintError.analyzerUnavailable }
        let enriched = await enricher.enrich(text)

        do {
            return try await performRequest(text: enriched, apiKey: apiKey, enableWebSearch: true)
        } catch FinePrintError.networkFailure {
            return try await performRequest(text: enriched, apiKey: apiKey, enableWebSearch: false)
        }
    }

    private func performRequest(text: String, apiKey: String, enableWebSearch: Bool) async throws -> FinePrintReport {
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent") else {
            throw FinePrintError.analyzerUnavailable
        }

        let prompt = """
        \(AnalysisPrompt.systemPrompt)
        Use any [WEBSITE CANCELLATION POLICY], [LIVE USER REVIEWS], and [PUBLIC CONSUMER COVERAGE] sections to judge cancellation friction and user sentiment. If the checkout page has no prices/terms or lists 5+ unrelated apps instead of one app's billing cycles, set captureTip telling the user to tap Buy on one app first or screenshot the checkout popup.
        Text:
        \(String(text.prefix(12_000)))
        """

        var body: [String: Any] = [
            "contents": [["parts": [["text": prompt]]]],
            "generationConfig": [
                "responseMimeType": "application/json",
                "temperature": 0.1,
                "thinkingConfig": ["thinkingLevel": enableWebSearch ? "MINIMAL" : "LOW"],
                "responseSchema": Self.responseSchema
            ]
        ]
        if enableWebSearch { body["tools"] = [["google_search": [:]]] }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 11
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw FinePrintError.networkFailure("Gemini request failed.")
        }
        return try Self.decodeReport(from: data, engineName: enableWebSearch ? "Gemini + Web" : "Gemini Flash")
    }

    static func decodeReport(from responseData: Data, engineName: String = "Gemini Flash") throws -> FinePrintReport {
        let envelope = try JSONDecoder().decode(GeminiResponseEnvelope.self, from: responseData)
        guard var rawJSON = envelope.candidates.first?.content.parts.first?.text else {
            throw FinePrintError.analyzerUnavailable
        }
        rawJSON = rawJSON.replacingOccurrences(of: "```json", with: "").replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let jsonData = rawJSON.data(using: .utf8) else { throw FinePrintError.analyzerUnavailable }
        return try JSONDecoder().decode(GeminiReportDTO.self, from: jsonData).toDomain(engineName: engineName)
    }

    private static var responseSchema: [String: Any] {
        [
            "type": "OBJECT",
            "properties": [
                "riskLevel": ["type": "STRING", "enum": ["high", "medium", "low"]],
                "headline": ["type": "STRING", "description": "Short punchy title, 5 words max"],
                "trueAnnualCost": ["type": "STRING", "description": "Compact yearly cost only, e.g. £415.48 / year or Not shown"],
                "estimatedYearlyGBP": ["type": "INTEGER"],
                "daysUntilCharge": ["type": "INTEGER"],
                "redFlags": ["type": "ARRAY", "items": ["type": "STRING"], "description": "1 to 2 ultra-short sentences on traps or cancellation policy"],
                "summary": ["type": "STRING", "description": "1 to 2 short plain-English sentences covering cost and cancellation policy"],
                "dealVerdict": ["type": "STRING", "nullable": true],
                "bestOption": ["type": "STRING", "nullable": true],
                "captureTip": ["type": "STRING", "nullable": true, "description": "ONLY set if no pricing/checkout terms appear or 5+ unrelated apps are listed; otherwise null."],
                "serviceName": ["type": "STRING", "nullable": true],
                "reputationWarning": ["type": "STRING", "description": "Required blunt one-liner (max 18 words) stating the #1 major complaint or praise real users report about this service (e.g. hard to cancel, surprise charges, freezing cards, or easy to cancel)."],
                "reputationRating": ["type": "STRING", "enum": ["good", "mixed", "bad", "unknown"]]
            ],
            "required": ["riskLevel", "headline", "trueAnnualCost", "estimatedYearlyGBP", "daysUntilCharge", "redFlags", "summary", "reputationRating", "reputationWarning"]
        ]
    }
}
