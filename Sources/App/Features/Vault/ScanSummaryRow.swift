import SwiftUI

struct ScanSummaryRow: View {
    let scan: SavedScan
    var isTracked: Bool = false
    let onSelect: () -> Void
    var onTrack: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onSelect) {
                HStack(spacing: 14) {
                    Circle()
                        .fill(scan.report.riskLevel.color)
                        .frame(width: 9, height: 9)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(scan.report.headline)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Text(scan.report.trueAnnualCost)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.55))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if let onTrack {
                let tint = isTracked ? RiskLevel.low.color : Theme.electricCrimson
                Button(action: onTrack) {
                    Label(isTracked ? "Tracked" : "Track", systemImage: isTracked ? "checkmark" : "plus")
                        .font(.caption.weight(.bold))
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundStyle(tint)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(tint.opacity(0.14), in: Capsule())
                        .overlay(Capsule().strokeBorder(tint.opacity(0.35), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(isTracked)
            }

            Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}
