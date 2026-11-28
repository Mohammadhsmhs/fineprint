import SwiftUI

public struct TrapDeckView: View {
    public let report: FinePrintReport
    @State private var currentPage = 0

    public init(report: FinePrintReport) {
        self.report = report
    }

    private var hasDealCard: Bool { report.dealVerdict != nil || report.bestOption != nil }
    private var pageCount: Int { hasDealCard ? 3 : 2 }

    public var body: some View {
        VStack(spacing: 12) {
            TabView(selection: $currentPage) {
                overviewCard.tag(0)
                detailsCard.tag(1)
                if hasDealCard { dealCard.tag(2) }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 315)
            .onChange(of: currentPage) { _, _ in Haptics.lightTap() }

            pageDots
        }
    }

    private var overviewCard: some View {
        deckCard(accent: report.riskLevel.color) {
            HStack {
                Label(report.riskLevel.badgeTitle, systemImage: report.riskLevel.symbolName)
                    .font(.caption.weight(.bold)).foregroundStyle(report.riskLevel.color)
                    .padding(.horizontal, 11).padding(.vertical, 6)
                    .background(report.riskLevel.color.opacity(0.16), in: Capsule())
                Spacer()
                if report.daysUntilCharge > 0 {
                    Text("Charges in \(report.daysUntilCharge)d")
                        .font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Color.white.opacity(0.09), in: Capsule())
                }
            }
            Spacer(minLength: 4)
            VStack(alignment: .leading, spacing: 6) {
                Text("Yearly Cost").font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.55))
                Text(report.trueAnnualCost)
                    .font(.system(size: 36, weight: .heavy, design: .rounded))
                    .foregroundStyle(report.riskLevel.gradient)
                    .contentTransition(.numericText())
                    .minimumScaleFactor(0.8).lineLimit(1)
            }
            Text(report.headline)
                .font(.title3.weight(.bold)).foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            Text(report.summary)
                .font(.subheadline).foregroundStyle(.white.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            swipeHint("Swipe for details", targetPage: 1)
        }
    }

    private var detailsCard: some View {
        deckCard(accent: report.riskLevel.color) {
            Text(report.captureTip != nil ? "How To Scan Better" : (report.riskLevel == .low ? "Good News" : "What We Found"))
                .font(.title3.weight(.bold)).foregroundStyle(.white)
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(report.redFlags.enumerated()), id: \.offset) { _, flag in
                    HStack(alignment: .top, spacing: 11) {
                        Image(systemName: report.riskLevel == .low ? "checkmark" : "bolt.fill")
                            .font(.system(size: 11, weight: .bold)).foregroundStyle(report.riskLevel.color)
                            .frame(width: 24, height: 24)
                            .background(report.riskLevel.color.opacity(0.16), in: Circle())
                        Text(flag)
                            .font(.subheadline).foregroundStyle(.white.opacity(0.92))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                if let tip = report.captureTip {
                    Label(tip, systemImage: "lightbulb.fill")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(RiskLevel.medium.color)
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(RiskLevel.medium.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 4)
            if hasDealCard { swipeHint("Swipe for deal check", targetPage: 2) }
        }
    }

    private var dealCard: some View {
        deckCard(accent: RiskLevel.low.color) {
            Label("Deal Check", systemImage: "tag.fill")
                .font(.title3.weight(.bold)).foregroundStyle(.white)
            VStack(alignment: .leading, spacing: 14) {
                if let bestOption = report.bestOption {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Best Choice").font(.caption.weight(.bold)).foregroundStyle(RiskLevel.low.color)
                        Text(bestOption).font(.body.weight(.semibold)).foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RiskLevel.low.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                if let dealVerdict = report.dealVerdict {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Promo Verdict").font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.58))
                        Text(dealVerdict).font(.subheadline).foregroundStyle(.white.opacity(0.9))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            Spacer(minLength: 4)
        }
    }

    private func deckCard<Content: View>(accent: Color, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) { content() }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                ZStack {
                    Theme.surface
                    RadialGradient(colors: [accent.opacity(0.22), .clear], center: .topLeading, startRadius: 10, endRadius: 260)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
                    .strokeBorder(Theme.specularBorder(tint: accent), lineWidth: Theme.cardBorderWidth)
            )
            .padding(.horizontal, 2)
    }

    private func swipeHint(_ title: String, targetPage: Int) -> some View {
        Button {
            withAnimation(Theme.revealSpring) { currentPage = targetPage }
        } label: {
            HStack(spacing: 4) { Spacer(); Text(title); Image(systemName: "arrow.right") }
                .font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.55))
        }
        .buttonStyle(.plain)
    }

    private var pageDots: some View {
        HStack(spacing: 7) {
            ForEach(0..<pageCount, id: \.self) { index in
                Button {
                    withAnimation(Theme.revealSpring) { currentPage = index }
                } label: {
                    Capsule()
                        .fill(index == currentPage ? report.riskLevel.color : Color.white.opacity(0.22))
                        .frame(width: index == currentPage ? 22 : 7, height: 7)
                }
                .buttonStyle(.plain)
            }
        }
        .animation(Theme.revealSpring, value: currentPage)
    }
}
