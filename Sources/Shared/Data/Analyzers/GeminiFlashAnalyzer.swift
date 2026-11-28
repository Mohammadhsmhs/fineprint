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

    func toDomain() -> FinePrintReport {
        let normalized = riskLevel.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let cleanDeal = dealVerdict?.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBest = bestOption?.trimmingCharacters(in: .whitespacesAndNewlines)
        return FinePrintReport(
            riskLevel: RiskLevel(rawValue: normalized) ?? .medium,
            headline: headline,
            trueAnnualCost: trueAnnualCost,
            estimatedYearlyGBP: max(0, estimatedYearlyGBP),
            daysUntilCharge: max(0, daysUntilCharge),
            redFlags: redFlags.isEmpty ? ["Review recurring billing terms carefully."] : redFlags,
            summary: summary,
            dealVerdict: (cleanDeal?.isEmpty == false) ? cleanDeal : nil,
            bestOption: (cleanBest?.isEmpty == false) ? cleanBest : nil
        )
    }
}

private struct GeminiResponseEnvelope: Decodable {
    struct Candidate: Decodable {
        struct Content: Decodable {
            struct Part: Decodable {
                let text: String?
            }
            let parts: [Part]
        }
        let content: Content
    }
    let candidates: [Candidate]
}

public struct GeminiFlashAnalyzer: TrapAnalyzerProtocol {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func analyze(text: String) async throws -> FinePrintReport {
        guard let apiKey = SecretsLoader.geminiAPIKey() else {
            throw FinePrintError.analyzerUnavailable
        }
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(apiKey)") else {
            throw FinePrintError.analyzerUnavailable
        }

        let prompt = """
        \(AnalysisPrompt.systemPrompt)
        Return ONLY valid JSON with keys: riskLevel (high|medium|low), headline (<6 words), trueAnnualCost, estimatedYearlyGBP (int), daysUntilCharge (int), redFlags (1-3 short strings), summary (1 simple sentence), dealVerdict (string or null if no promo/discount), bestOption (string or null if only one plan).
        Text:
        \(String(text.prefix(8000)))
        """

        let body: [String: Any] = [
            "contents": [["parts": [["text": prompt]]]],
            "generationConfig": [
                "responseMimeType": "application/json",
                "temperature": 0.1
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw FinePrintError.networkFailure("Gemini Flash request failed.")
        }

        let envelope = try JSONDecoder().decode(GeminiResponseEnvelope.self, from: data)
        guard let rawJSON = envelope.candidates.first?.content.parts.first?.text,
              let jsonData = rawJSON.data(using: .utf8) else {
            throw FinePrintError.analyzerUnavailable
        }
        return try JSONDecoder().decode(GeminiReportDTO.self, from: jsonData).toDomain()
    }
}
