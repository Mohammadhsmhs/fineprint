import Foundation

public struct HeuristicTrapAnalyzer: TrapAnalyzerProtocol {
    private enum Cadence {
        case weekly, biweekly, monthly, quarterly, yearly

        var multiplier: Double {
            switch self {
            case .weekly: return 52
            case .biweekly: return 26
            case .monthly: return 12
            case .quarterly: return 4
            case .yearly: return 1
            }
        }
    }

    private struct PriceMatch {
        let symbol: String
        let amount: Double
        let cadence: Cadence

        var annualAmount: Double { amount * cadence.multiplier }

        var gbpRate: Double {
            switch symbol {
            case "$": return 0.79
            case "€": return 0.85
            default: return 1.0
            }
        }

        var annualGBP: Int { Int((annualAmount * gbpRate).rounded()) }
    }

    public init() {}

    public func analyze(text: String) async throws -> FinePrintReport {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw FinePrintError.emptyInput }

        let lowered = trimmed.lowercased()
        let price = highestRecurringPrice(in: lowered)
        let trialDays = extractTrialDays(in: lowered)
        let hasAutoRenew = matchesAny(lowered, terms: ["auto-renew", "auto renew", "renews automatically", "automatically renew", "unless cancel"])
        let hasNonRefundable = matchesAny(lowered, terms: ["non-refundable", "nonrefundable", "no refund", "final sale"])
        let hasNoticeWindow = matchesAny(lowered, terms: ["hours before", "days written notice", "days notice", "notice required", "before trial ends"])
        let hasExtraFee = matchesAny(lowered, terms: ["platform fee", "admin fee", "service fee", "activation fee", "processing fee"])

        var flags: [String] = []
        if let price {
            let formattedAnnual = formatCurrency(price.annualAmount, symbol: price.symbol)
            if price.cadence == .weekly || price.cadence == .biweekly {
                flags.append("Disguised \(price.symbol)\(formatAmount(price.amount))/wk billing equals \(formattedAnnual)/yr.")
            } else if hasAutoRenew || trialDays > 0 {
                flags.append("Recurring charge totals \(formattedAnnual) per year.")
            }
        }
        if trialDays > 0 {
            flags.append("\(trialDays)-day trial converts straight into paid billing.")
        }
        if hasAutoRenew {
            flags.append("Auto-renews unless cancelled ahead of the deadline.")
        }
        if hasNonRefundable {
            flags.append("Non-refundable once the charge hits your card.")
        }
        if hasNoticeWindow && flags.count < 3 {
            flags.append("Strict cancellation notice window applies before renewal.")
        }
        if hasExtraFee && flags.count < 3 {
            flags.append("Extra platform or admin fees inflate the base price.")
        }

        let yearlyGBP = price?.annualGBP ?? 0
        let risk: RiskLevel = {
            if (price?.cadence == .weekly && yearlyGBP >= 100) || yearlyGBP >= 180 || (trialDays > 0 && hasAutoRenew) || flags.count >= 2 {
                return .high
            }
            if yearlyGBP > 0 || trialDays > 0 || hasAutoRenew || hasNonRefundable {
                return .medium
            }
            return .low
        }()

        let costLabel = price.map { "\(formatCurrency($0.annualAmount, symbol: $0.symbol)) / year" } ?? "None detected"
        let headline: String = {
            switch risk {
            case .high:
                if yearlyGBP > 0 { return "£\(yearlyGBP)/yr Auto-Renewal Trap" }
                return "High-Risk Renewal Trap"
            case .medium:
                return yearlyGBP > 0 ? "£\(yearlyGBP)/yr Recurring Charge" : "Caution: Check Terms"
            case .low:
                return "No Hidden Trap Detected"
            }
        }()

        let finalFlags = flags.isEmpty
            ? ["No recurring weekly trap or forced auto-renewal clause spotted."]
            : Array(flags.prefix(3))

        let summary: String = {
            switch risk {
            case .high:
                if trialDays > 0, let price {
                    return "After a \(trialDays)-day trial, this auto-renews at \(formatCurrency(price.annualAmount, symbol: price.symbol))/yr—cancel early if you only want a test."
                }
                return "This offer stacks recurring charges and renewal friction that can cost £\(yearlyGBP) per year."
            case .medium:
                return "Some recurring or restrictive terms appear here, so double-check cancellation timing before paying."
            case .low:
                return "No sneaky recurring billing or short-trial auto-renewal trap was detected in this text."
            }
        }()

        return FinePrintReport(
            riskLevel: risk,
            headline: headline,
            trueAnnualCost: costLabel,
            estimatedYearlyGBP: yearlyGBP,
            daysUntilCharge: trialDays,
            redFlags: finalFlags,
            summary: summary
        )
    }

    private func highestRecurringPrice(in text: String) -> PriceMatch? {
        let pattern = #"([£$€])\s?(\d+(?:\.\d{1,2})?)\s*(?:/|per\s+|every\s+)?\s*(week|wk|weekly|bi-weekly|biweekly|month|mo|monthly|quarter|quarterly|year|yr|annual|annually)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        let matches = regex.matches(in: text, range: range)

        var best: PriceMatch?
        for match in matches {
            guard
                let symRange = Range(match.range(at: 1), in: text),
                let numRange = Range(match.range(at: 2), in: text),
                let unitRange = Range(match.range(at: 3), in: text),
                let amount = Double(text[numRange])
            else { continue }

            let unit = String(text[unitRange]).lowercased()
            let cadence: Cadence
            if unit.contains("bi") { cadence = .biweekly }
            else if unit.hasPrefix("w") { cadence = .weekly }
            else if unit.hasPrefix("m") { cadence = .monthly }
            else if unit.hasPrefix("q") { cadence = .quarterly }
            else { cadence = .yearly }

            let candidate = PriceMatch(symbol: String(text[symRange]), amount: amount, cadence: cadence)
            if best == nil || candidate.annualGBP > best!.annualGBP {
                best = candidate
            }
        }
        return best
    }

    private func extractTrialDays(in text: String) -> Int {
        let pattern = #"(\d+)\s*[-\s]?(day|days|week|weeks|month|months)\s*(?:free\s*)?trial"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let countRange = Range(match.range(at: 1), in: text),
              let unitRange = Range(match.range(at: 2), in: text),
              let count = Int(text[countRange]) else {
            return 0
        }
        let unit = text[unitRange].lowercased()
        if unit.hasPrefix("w") { return count * 7 }
        if unit.hasPrefix("m") { return count * 30 }
        return count
    }

    private func matchesAny(_ text: String, terms: [String]) -> Bool {
        terms.contains { text.contains($0) }
    }

    private func formatAmount(_ value: Double) -> String {
        String(format: "%.2f", value)
    }

    private func formatCurrency(_ value: Double, symbol: String) -> String {
        "\(symbol)\(String(format: "%.2f", value))"
    }
}
