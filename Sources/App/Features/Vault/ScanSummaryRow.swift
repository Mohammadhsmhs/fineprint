import SwiftUI

struct ScanSummaryRow: View {
    let scan: SavedScan

    var body: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(scan.report.riskLevel.color)
                .frame(width: 9, height: 9)

            Text(scan.report.headline)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)

            Spacer(minLength: 10)

            Text(scan.report.trueAnnualCost)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.55))
                .lineLimit(1)

            Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}
