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
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 2) {
                Text("TRUE ANNUAL COST")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .tracking(0.6)

                Text(report.trueAnnualCost)
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(report.riskLevel.color)
                    .contentTransition(.numericText())
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(report.redFlags.enumerated()), id: \.offset) { _, flag in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "bolt.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(report.riskLevel.color)
                            .padding(.top, 2)

                        Text(flag)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Text(report.summary)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                if isExportStyle {
                    Color(.systemBackground)
                } else {
                    Rectangle().fill(.regularMaterial)
                }
                report.riskLevel.ambientGlow
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
                .strokeBorder(report.riskLevel.color.opacity(0.45), lineWidth: Theme.cardBorderWidth)
        )
    }

    private var headerRow: some View {
        HStack {
            Label(report.riskLevel.badgeTitle, systemImage: report.riskLevel.symbolName)
                .font(.caption2.weight(.heavy))
                .tracking(0.5)
                .foregroundStyle(report.riskLevel.color)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(report.riskLevel.color.opacity(0.14), in: Capsule())

            Spacer()

            Text("FinePrint")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }
}
