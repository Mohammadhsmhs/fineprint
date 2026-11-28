import Foundation

public struct HeuristicTrapAnalyzer: TrapAnalyzerProtocol {
    private enum Cadence: Hashable {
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

        var label: String {
            switch self {
            case .weekly: return "Weekly"
            case .biweekly: return "Bi-weekly"
            case .monthly: return "Monthly"
            case .quarterly: return "Quarterly"
            case .yearly: return "Annual"
            }
        }
    }

    private struct PriceMatch: Hashable {
        let symbol: String
        let amount: Double
        let cadence: Cadence

        var annualAmount: Double { amount * cadence.multiplier }
        var gbpRate: Double { symbol == "$" ? 0.79 : (symbol == "€" ? 0.85 : 1.0) }
        var annualGBP: Int { Int((annualAmount * gbpRate).rounded()) }
    }

    public init() {}

    public func analyze(text: String) async throws -> FinePrintReport {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw FinePrintError.emptyInput }
        let checkoutPart = trimmed.components(separatedBy: "[WEBSITE CANCELLATION POLICY]").first ?? trimmed
        let lowered = trimmed.lowercased()
        let distinctPrices = Array(Set(allRecurringPrices(in: checkoutPart.lowercased()))).sorted { $0.annualGBP < $1.annualGBP }
        let cheapest = distinctPrices.first
        let priciest = distinctPrices.last
        let trialDays = extractTrialDays(in: lowered)
        let hasOneTimePrice = lowered.range(of: #"[£$€]\s?\d+(?:\.\d{1,2})?"#, options: .regularExpression) != nil

        if distinctPrices.isEmpty && !hasOneTimePrice && trialDays == 0 {
            return FinePrintReport(
                riskLevel: .medium,
                headline: "No Checkout Terms Found",
                trueAnnualCost: "Not shown on page",
                estimatedYearlyGBP: 0,
                daysUntilCharge: 0,
                redFlags: [
                    "This looks like a general overview page without final billing terms.",
                    "Open the plan's Buy / Checkout popup first, or screenshot the payment screen."
                ],
                summary: "Tap Buy or Choose Plan on the website first, then share that checkout screen or a screenshot.",
                captureTip: "Tap Buy or Choose Plan on the website first (or screenshot the payment popup), then share that screen to FinePrint.",
                engineName: "Offline"
            )
        }

        if distinctPrices.count >= 5 {
            return FinePrintReport(
                riskLevel: .medium,
                headline: "Pick One App First",
                trueAnnualCost: "Too many plans on page",
                estimatedYearlyGBP: 0,
                daysUntilCharge: 0,
                redFlags: [
                    "This page lists \(distinctPrices.count) different plans instead of one app's billing cycles.",
                    "FinePrint works best on a single app's Buy / Checkout popup."
                ],
                summary: "Select one app on the website first (tap Buy / Choose Plan), then share that checkout screen or a screenshot.",
                captureTip: "Tap Buy on the single app you want so only its Monthly / Annual billing cycles show, then share that page or screenshot it.",
                engineName: "Offline"
            )
        }

        let nonNegated = lowered.replacingOccurrences(of: "no auto-renew", with: "")
            .replacingOccurrences(of: "no auto renew", with: "")
            .replacingOccurrences(of: "not auto-renew", with: "")
        let hasAutoRenew = hasAny(nonNegated, ["auto-renew", "auto renew", "renews automatically", "automatically renew", "unless cancel"])
        let hasContractTrap = hasAny(lowered, ["annual, billed monthly", "early cancellation", "cancellation fee", "50% of remaining", "remaining contract"])
        let hasNonRefundable = hasAny(lowered, ["non-refundable", "nonrefundable", "no refund", "final sale"])
        let hasNoticeWindow = hasAny(lowered, ["hours before", "days written notice", "days notice", "notice required", "before trial ends"])
        let hasExtraFee = hasAny(lowered, ["platform fee", "admin fee", "service fee", "activation fee", "processing fee"])

        let bestOption = makeBestOption(cheapest: cheapest, priciest: priciest)
        let dealVerdict = makeDealVerdict(in: lowered, priciest: priciest)
        let primary = bestOption != nil ? cheapest : priciest

        var flags: [String] = []
        if let priciest, priciest.cadence == .weekly || priciest.cadence == .biweekly {
            flags.append("Disguised \(priciest.symbol)\(String(format: "%.2f", priciest.amount))/wk billing equals \(currency(priciest.annualAmount, priciest.symbol))/yr.")
        }
        if hasContractTrap { flags.append("12-month lock-in: cancelling early can trigger a 50% contract penalty.") }
        if trialDays > 0 { flags.append("\(trialDays)-day trial turns into paid billing automatically.") }
        if hasAutoRenew { flags.append("Auto-renews unless you cancel before the cutoff.") }
        if hasNonRefundable && flags.count < 3 { flags.append("No refunds once the payment goes through.") }
        if hasNoticeWindow && flags.count < 3 { flags.append("Requires advance notice to cancel in time.") }
        if hasExtraFee && flags.count < 3 { flags.append("Extra fees add to the advertised price.") }

        let yearlyGBP = primary?.annualGBP ?? 0
        let risk: RiskLevel = {
            if (priciest?.cadence == .weekly && (priciest?.annualGBP ?? 0) >= 100)
                || (yearlyGBP >= 180 && bestOption == nil) || (trialDays > 0 && hasAutoRenew) || hasContractTrap { return .high }
            if yearlyGBP > 0 || trialDays > 0 || hasAutoRenew || hasNonRefundable { return .medium }
            return .low
        }()

        let costLabel = primary.map { "\(currency($0.annualAmount, $0.symbol)) / year" } ?? "None detected"
        let headline: String = switch risk {
        case .high: yearlyGBP > 0 ? "£\(yearlyGBP)/yr Auto-Renewal Trap" : "High-Risk Renewal Trap"
        case .medium: yearlyGBP > 0 ? "£\(yearlyGBP)/yr Recurring Plan" : "Check These Terms"
        case .low: "No Hidden Trap Spotted"
        }
        let summary: String = switch risk {
        case .high:
            trialDays > 0 && primary != nil
                ? "After your \(trialDays)-day trial, this charges \(currency(primary!.annualAmount, primary!.symbol))/yr automatically—set a reminder now."
                : (hasContractTrap
                    ? "Watch out: 'annual, billed monthly' locks you into a 12-month contract worth £\(yearlyGBP)/yr."
                    : "Watch out: recurring charges and strict cancellation terms could cost you £\(yearlyGBP) a year.")
        case .medium: bestOption != nil ? "Compare the billing cycles on the Deal Check card before buying." : "Some recurring terms apply—check how to cancel before paying."
        case .low: "No sneaky weekly billing or forced auto-renewal trap showed up here."
        }

        let repRating: ReputationRating = risk == .high ? .bad : (risk == .medium ? .mixed : .good)
        let repNote = risk == .high
            ? "Scam-like billing pattern detected — check online reviews before paying."
            : (risk == .medium ? "Recurring billing terms apply — check reviews for cancel ease." : "Transparent terms with no sneaky renewal trap.")
        return FinePrintReport(
            riskLevel: risk, headline: headline, trueAnnualCost: costLabel,
            estimatedYearlyGBP: yearlyGBP, daysUntilCharge: trialDays,
            redFlags: flags.isEmpty ? ["No recurring trap or forced auto-renewal found."] : Array(flags.prefix(3)),
            summary: summary, dealVerdict: dealVerdict, bestOption: bestOption,
            engineName: "Offline", reputationWarning: repNote, reputationRating: repRating
        )
    }

    private func makeBestOption(cheapest: PriceMatch?, priciest: PriceMatch?) -> String? {
        guard let cheapest, let priciest, cheapest.annualGBP < priciest.annualGBP else { return nil }
        let savings = priciest.annualGBP - cheapest.annualGBP
        guard savings >= 5 else { return nil }
        if cheapest.cadence == priciest.cadence {
            return "Cheaper option (\(currency(cheapest.annualAmount, cheapest.symbol))/yr) saves £\(savings)/yr vs \(currency(priciest.annualAmount, priciest.symbol))/yr."
        }
        return "Pick \(cheapest.cadence.label) (\(currency(cheapest.annualAmount, cheapest.symbol))/yr) — saves £\(savings)/yr vs \(priciest.cadence.label)."
    }

    private func makeDealVerdict(in text: String, priciest: PriceMatch?) -> String? {
        let hasPromo = hasAny(text, ["black friday", "cyber monday", "% off", "was £", "was $", "was €", "promo", "discount", "deal", "intro"])
        guard hasPromo else { return nil }
        if hasAny(text, ["renews at standard", "regular price", "then £", "then $", "then €", "after promo"]) || priciest?.cadence == .weekly {
            return "Watch out — intro discount jumps to full renewal price later."
        }
        return (text.contains("% off") || text.contains("was "))
            ? "Real price cut — cheaper than the regular rate, just check renewal."
            : "Promo deal — verify whether the renewal price increases later."
    }

    private func allRecurringPrices(in text: String) -> [PriceMatch] {
        let pattern = #"([£$€])\s?(\d+(?:\.\d{1,2})?)\s*(?:/|per\s+|every\s+)?\s*(week|wk|weekly|bi-weekly|biweekly|month|mo|monthly|quarter|quarterly|year|yr|annual|annually)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { match in
            guard let fullRange = Range(match.range, in: text),
                  let symRange = Range(match.range(at: 1), in: text),
                  let numRange = Range(match.range(at: 2), in: text),
                  let unitRange = Range(match.range(at: 3), in: text),
                  let amount = Double(text[numRange]) else { return nil }
            let prefixStart = text.index(fullRange.lowerBound, offsetBy: -14, limitedBy: text.startIndex) ?? text.startIndex
            let prefix = text[prefixStart..<fullRange.lowerBound]
            if prefix.contains("was ") || prefix.contains("regularly ") || prefix.contains("instead of ") { return nil }
            let unit = String(text[unitRange]).lowercased()
            let cadence: Cadence = unit.contains("bi") ? .biweekly
                : (unit.hasPrefix("w") ? .weekly : (unit.hasPrefix("m") ? .monthly : (unit.hasPrefix("q") ? .quarterly : .yearly)))
            return PriceMatch(symbol: String(text[symRange]), amount: amount, cadence: cadence)
        }
    }

    private func extractTrialDays(in text: String) -> Int {
        let pattern = #"(\d+)\s*[-\s]?(day|days|week|weeks|month|months)\s*(?:free\s*)?trial"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let countRange = Range(match.range(at: 1), in: text),
              let unitRange = Range(match.range(at: 2), in: text),
              let count = Int(text[countRange]) else { return 0 }
        let unit = text[unitRange].lowercased()
        return unit.hasPrefix("w") ? count * 7 : (unit.hasPrefix("m") ? count * 30 : count)
    }

    private func hasAny(_ text: String, _ terms: [String]) -> Bool { terms.contains { text.contains($0) } }
    private func currency(_ value: Double, _ symbol: String) -> String { "\(symbol)\(String(format: "%.2f", value))" }
}
