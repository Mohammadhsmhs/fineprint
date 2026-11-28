import SwiftUI

struct ScanSummaryRow: View {
    let scan: SavedScan

    var body: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(scan.report.riskLevel.color)
                .frame(width: 11, height: 11)
                .shadow(color: scan.report.riskLevel.color.opacity(0.6), radius: 4)

            VStack(alignment: .leading, spacing: 4) {
                Text(scan.report.headline)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)

                Text(subtitleText)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.65))
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white.opacity(0.35))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Theme.specularBorder(tint: scan.report.riskLevel.color), lineWidth: 1)
        )
    }

    private var subtitleText: String {
        if let best = scan.report.bestOption {
            return "\(scan.report.trueAnnualCost) · \(best)"
        }
        if scan.report.daysUntilCharge > 0 {
            return "\(scan.report.trueAnnualCost) · \(scan.report.daysUntilCharge)d trial"
        }
        return scan.report.trueAnnualCost
    }
}
