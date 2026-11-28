import SwiftUI

public struct TrapCardView: View {
    public let report: FinePrintReport
    public var isExportStyle: Bool = false

    public init(report: FinePrintReport, isExportStyle: Bool = false) {
        self.report = report
        self.isExportStyle = isExportStyle
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            headerRow

            Text(report.headline)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            costWell

            VStack(alignment: .leading, spacing: 9) {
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
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.68))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 2)
        }
        .padding(18)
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
                .font(.caption2.weight(.heavy))
                .tracking(0.6)
                .foregroundStyle(report.riskLevel.color)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(report.riskLevel.color.opacity(0.16), in: Capsule())

            if report.daysUntilCharge > 0 {
                Text("\(report.daysUntilCharge)d trial")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.82))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.08), in: Capsule())
            }

            Spacer()

            Text("FINEPRINT")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundStyle(.white.opacity(0.38))
        }
    }

    private var costWell: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("TRUE ANNUAL COST")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.55))
                .tracking(0.8)

            Text(report.trueAnnualCost)
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .foregroundStyle(report.riskLevel.gradient)
                .contentTransition(.numericText())
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(report.riskLevel.color.opacity(0.22), lineWidth: 1)
        )
    }
}
