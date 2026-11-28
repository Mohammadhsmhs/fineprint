import SwiftUI

public struct TrapCardView: View {
    public let report: FinePrintReport
    public var isExportStyle: Bool = false

    public init(report: FinePrintReport, isExportStyle: Bool = false) {
        self.report = report
        self.isExportStyle = isExportStyle
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            headerRow

            Text(report.headline)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            costWell

            if report.dealVerdict != nil || report.bestOption != nil {
                dealBox
            }

            VStack(alignment: .leading, spacing: 11) {
                ForEach(Array(report.redFlags.enumerated()), id: \.offset) { _, flag in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(report.riskLevel.color)
                            .frame(width: 22, height: 22)
                            .background(report.riskLevel.color.opacity(0.16), in: Circle())

                        Text(flag)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.92))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(report.riskLevel.color.opacity(0.75))
                    .frame(width: 3)

                Text(report.summary)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                Theme.surface
                report.riskLevel.ambientGlow
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [report.riskLevel.color.opacity(0.65), report.riskLevel.color.opacity(0.18)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: Theme.cardBorderWidth
                )
        )
        .shadow(
            color: isExportStyle ? report.riskLevel.color.opacity(0.24) : .black.opacity(0.35),
            radius: isExportStyle ? 18 : 12,
            y: 6
        )
    }

    private var headerRow: some View {
        HStack(spacing: 8) {
            Label(report.riskLevel.badgeTitle, systemImage: report.riskLevel.symbolName)
                .font(.caption.weight(.bold))
                .foregroundStyle(report.riskLevel.color)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(report.riskLevel.color.opacity(0.16), in: Capsule())

            Spacer()

            if report.daysUntilCharge > 0 {
                Text("\(report.daysUntilCharge)d left")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.09), in: Capsule())
            }
        }
    }

    private var costWell: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Yearly Cost")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.58))

            Text(report.trueAnnualCost)
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .foregroundStyle(report.riskLevel.gradient)
                .contentTransition(.numericText())
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(report.riskLevel.color.opacity(0.22), lineWidth: 1)
        )
    }

    private var dealBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let bestOption = report.bestOption {
                Label(bestOption, systemImage: "star.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(RiskLevel.low.color)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let dealVerdict = report.dealVerdict {
                Label(dealVerdict, systemImage: "tag.fill")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(RiskLevel.low.color.opacity(0.25), lineWidth: 1)
        )
    }
}
