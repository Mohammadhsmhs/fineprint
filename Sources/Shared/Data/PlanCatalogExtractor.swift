import Foundation

public struct PlanCatalogExtractor: PlanCatalogExtractorProtocol {
    private static let knownApps: [(name: String, isBundle: Bool, includes: [String])] = [
        ("Creative Cloud All Apps", true, []),
        ("Creative Cloud Pro", true, []),
        ("Creative Cloud", true, []),
        ("Photography Plan", true, ["photoshop", "lightroom"]),
        ("Photography", true, ["photoshop", "lightroom"]),
        ("Premiere Pro", false, ["premiere pro"]),
        ("After Effects", false, ["after effects"]),
        ("Substance 3D", false, ["substance 3d"]),
        ("Acrobat Pro", false, ["acrobat pro"]),
        ("Adobe Express", false, ["adobe express"]),
        ("Photoshop", false, ["photoshop"]),
        ("Illustrator", false, ["illustrator"]),
        ("InDesign", false, ["indesign"]),
        ("Lightroom", false, ["lightroom"]),
        ("Audition", false, ["audition"]),
        ("Animate", false, ["animate"]),
        ("Dreamweaver", false, ["dreamweaver"]),
        ("Acrobat", false, ["acrobat"]),
        ("Microsoft 365", true, []),
        ("Apple One", true, []),
        ("iCloud+", false, ["icloud+"])
    ]

    private static let ignoredLineTerms = [
        "buy now", "free trial", "start trial", "subscribe", "annual, billed monthly",
        "billed monthly", "billed annually", "early cancellation", "incl. vat", "per month", "per year"
    ]

    public init() {}

    public func extractPlans(from text: String) -> [DetectedPlan] {
        let pattern = #"([£$€])\s?(\d+(?:\.\d{1,2})?)\s*(?:/|per\s+|every\s+)?\s*(week|wk|weekly|bi-weekly|biweekly|month|mo|monthly|quarter|quarterly|year|yr|annual|annually)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return [] }

        let matches = regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
        var plans: [DetectedPlan] = []
        var seenNames: Set<String> = []

        for match in matches {
            guard let fullRange = Range(match.range, in: text),
                  let symRange = Range(match.range(at: 1), in: text),
                  let numRange = Range(match.range(at: 2), in: text),
                  let unitRange = Range(match.range(at: 3), in: text),
                  let amount = Double(text[numRange]) else { continue }

            let prefixStart = text.index(fullRange.lowerBound, offsetBy: -14, limitedBy: text.startIndex) ?? text.startIndex
            let prefix = text[prefixStart..<fullRange.lowerBound].lowercased()
            if prefix.contains("was ") || prefix.contains("regularly ") || prefix.contains("instead of ") { continue }

            let symbol = String(text[symRange])
            let unit = String(text[unitRange]).lowercased()
            let (mult, unitShort) = cadenceInfo(for: unit)
            let annualAmount = amount * mult
            let gbpRate = symbol == "$" ? 0.79 : (symbol == "€" ? 0.85 : 1.0)
            let annualGBP = Int((annualAmount * gbpRate).rounded())

            guard let resolved = resolvePlanIdentity(before: fullRange.lowerBound, in: text) else { continue }
            let normalizedKey = resolved.name.lowercased()
            guard !seenNames.contains(normalizedKey) else { continue }
            seenNames.insert(normalizedKey)

            plans.append(DetectedPlan(
                id: normalizedKey.replacingOccurrences(of: " ", with: "-"),
                name: resolved.name,
                priceDisplay: "\(symbol)\(String(format: "%.2f", amount))/\(unitShort)",
                annualGBP: annualGBP,
                annualDisplay: "\(symbol)\(String(format: "%.2f", annualAmount))",
                isBundle: resolved.isBundle,
                includedApps: resolved.includes
            ))
        }
        return plans
    }

    public static func buildFocusedContext(
        rawText: String,
        allPlans: [DetectedPlan],
        selectedPlan: DetectedPlan?
    ) -> String {
        guard let selected = selectedPlan else { return rawText }

        let selectedKey = selected.name.lowercased()
        let bundles = allPlans.filter { $0.isBundle && $0.id != selected.id }
        let coveringBundle = bundles
            .filter { bundle in
                bundle.includedApps.isEmpty || bundle.includedApps.contains(selectedKey)
            }
            .min { $0.annualGBP < $1.annualGBP }

        var bestMathLine = ""
        if let bundle = coveringBundle {
            let diff = selected.annualGBP - bundle.annualGBP
            if diff >= 5 {
                bestMathLine = "Pick \(bundle.name) (\(bundle.annualDisplay)/yr) — saves £\(diff)/yr vs \(selected.name) alone."
            }
        }

        return """
        [USER SELECTED APPS: \(selected.name)]
        [SELECTED ANNUAL GBP: \(selected.annualGBP)]
        [SELECTED ANNUAL DISPLAY: \(selected.annualDisplay) / year]
        [BEST VALUE MATH: \(bestMathLine)]
        [RAW PAGE TEXT]
        \(rawText)
        """
    }

    private func resolvePlanIdentity(
        before index: String.Index,
        in text: String
    ) -> (name: String, isBundle: Bool, includes: [String])? {
        let lookbackStart = text.index(index, offsetBy: -140, limitedBy: text.startIndex) ?? text.startIndex
        let snippet = String(text[lookbackStart..<index])
        let lowered = snippet.lowercased()

        var bestMatch: (range: Range<String.Index>, entry: (name: String, isBundle: Bool, includes: [String]))?
        for entry in Self.knownApps {
            if let range = lowered.range(of: entry.name.lowercased(), options: .backwards) {
                if bestMatch == nil || range.upperBound > bestMatch!.range.upperBound {
                    bestMatch = (range, entry)
                }
            }
        }
        if let bestMatch {
            return (bestMatch.entry.name, bestMatch.entry.isBundle, bestMatch.entry.includes)
        }

        let candidates = snippet.components(separatedBy: CharacterSet(charactersIn: "\n•|"))
            .map { $0.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ":-–"))) }
            .filter { line in
                let lower = line.lowercased()
                return line.count >= 3 && line.count <= 42
                    && !Self.ignoredLineTerms.contains(where: { lower.contains($0) })
                    && line.rangeOfCharacter(from: .letters) != nil
            }
        guard let fallback = candidates.last else { return nil }
        let lower = fallback.lowercased()
        let isBundle = lower.contains("all apps") || lower.contains("bundle") || lower.contains("suite") || lower.contains("pro")
        return (fallback, isBundle, isBundle ? [] : [lower])
    }

    private func cadenceInfo(for unit: String) -> (Double, String) {
        if unit.contains("bi") { return (26, "2wk") }
        if unit.hasPrefix("w") { return (52, "wk") }
        if unit.hasPrefix("m") { return (12, "mo") }
        if unit.hasPrefix("q") { return (4, "qtr") }
        return (1, "yr")
    }
}
