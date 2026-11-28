import Foundation

public struct ResilientTrapAnalyzer: TrapAnalyzerProtocol {
    private let chain: [any TrapAnalyzerProtocol]
    private let strategyTimeoutSeconds: Double

    public init(
        chain: [any TrapAnalyzerProtocol] = [
            AppleIntelligenceAnalyzer(),
            GeminiFlashAnalyzer(),
            HeuristicTrapAnalyzer()
        ],
        strategyTimeoutSeconds: Double = 6.0
    ) {
        self.chain = chain
        self.strategyTimeoutSeconds = strategyTimeoutSeconds
    }

    public func analyze(text: String) async throws -> FinePrintReport {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw FinePrintError.emptyInput
        }

        for (index, analyzer) in chain.enumerated() {
            let isLast = index == chain.count - 1
            if isLast {
                if let report = try? await analyzer.analyze(text: trimmed) {
                    return report
                }
            } else if let report = try? await AsyncTimeout.run(
                seconds: strategyTimeoutSeconds,
                operation: { try await analyzer.analyze(text: trimmed) }
            ) {
                return report
            }
        }
        throw FinePrintError.analyzerUnavailable
    }
}
