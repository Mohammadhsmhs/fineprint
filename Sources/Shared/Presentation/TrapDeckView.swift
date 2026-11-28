import SwiftUI

public struct TrapDeckView: View {
    public let report: FinePrintReport
    @State private var currentPage = 0

    public init(report: FinePrintReport) {
        self.report = report
    }

    private var hasDealCard: Bool { report.dealVerdict != nil || report.bestOption != nil }
    private var pageCount: Int { hasDealCard ? 3 : 2 }

    private var feedbackStyle: (title: String, icon: String, color: Color) {
        let rating = report.reputationRating ?? (report.reputationWarning != nil ? .bad : .unknown)
        switch rating {
        case .good: return ("Good Rep", "hand.thumbsup.fill", RiskLevel.low.color)
        case .mixed: return ("Mixed Reviews", "exclamationmark.bubble.fill", RiskLevel.medium.color)
        case .bad: return ("Bad Rep", "hand.thumbsdown.fill", RiskLevel.high.color)
        case .unknown: return ("Unverified", "questionmark.circle", .white.opacity(0.65))
        }
    }

    public var body: some View {
        VStack(spacing: 14) {
            TabView(selection: $currentPage) {
                overviewCard.tag(0)
                detailsCard.tag(1)
                if hasDealCard { dealCard.tag(2) }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 385)
            .onChange(of: currentPage) { _, _ in Haptics.lightTap() }

            HStack {
                pageDots
                Spacer()
                if let engine = report.engineName {
                    Text(engine).font(.caption2).foregroundStyle(.white.opacity(0.38))
                }
            }
            .padding(.horizontal, 4)
        }
    }

    private var overviewCard: some View {
        let feedback = feedbackStyle
        let feedbackNote = report.reputationWarning ?? report.summary

        return deckCard {
            HStack {
                Label(report.riskLevel.badgeTitle, systemImage: report.riskLevel.symbolName)
                    .font(.caption.weight(.bold)).foregroundStyle(report.riskLevel.color)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(report.riskLevel.color.opacity(0.14), in: Capsule())
                Spacer()
                if report.daysUntilCharge > 0 {
                    Text("\(report.daysUntilCharge)d free").font(.caption.weight(.medium)).foregroundStyle(.white.opacity(0.65))
                }
            }

            Spacer(minLength: 4)

            VStack(alignment: .leading, spacing: 6) {
                Text(report.trueAnnualCost)
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(report.riskLevel.gradient)
                    .contentTransition(.numericText()).minimumScaleFactor(0.75).lineLimit(1)
                Text(report.headline)
                    .font(.title3.weight(.bold)).foregroundStyle(.white)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("WHAT USERS SAY")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.6)
                        .foregroundStyle(.white.opacity(0.5))
                    Spacer()
                    Label(feedback.title, systemImage: feedback.icon)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(feedback.color)
                }
                Text(feedbackNote)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(2)
                    .truncationMode(.tail)
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(feedback.color.opacity(0.11), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Spacer(minLength: 2)
            swipeHint("Swipe for full details", targetPage: 1)
        }
    }

    private var detailsCard: some View {
        let feedback = feedbackStyle
        let needsCaptureTip = report.estimatedYearlyGBP == 0 && report.captureTip != nil

        return deckCard {
            Text(needsCaptureTip ? "How To Scan Better" : (report.riskLevel == .low ? "Good News" : "Details"))
                .font(.title3.weight(.bold)).foregroundStyle(.white)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(report.summary)
                        .font(.subheadline).foregroundStyle(.white.opacity(0.88))
                        .fixedSize(horizontal: false, vertical: true)

                    ForEach(Array(report.redFlags.prefix(2).enumerated()), id: \.offset) { _, flag in
                        HStack(alignment: .top, spacing: 10) {
                            Circle().fill(report.riskLevel.color).frame(width: 6, height: 6).padding(.top, 7)
                            Text(flag).font(.subheadline).foregroundStyle(.white.opacity(0.82))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if let warning = report.reputationWarning {
                        calloutBox(title: "What Users Say · \(feedback.title)", text: warning, color: feedback.color)
                    }
                    if needsCaptureTip, let tip = report.captureTip {
                        calloutBox(title: "Tip", text: tip, color: RiskLevel.medium.color)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if hasDealCard { swipeHint("Swipe for best deal", targetPage: 2) }
        }
    }

    private var dealCard: some View {
        deckCard {
            Text("Best Deal").font(.title3.weight(.bold)).foregroundStyle(.white)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    if let bestOption = report.bestOption {
                        calloutBox(title: "Best Choice", text: bestOption, color: RiskLevel.low.color)
                    }
                    if let dealVerdict = report.dealVerdict {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Promo Check").font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.5))
                            Text(dealVerdict).font(.subheadline).foregroundStyle(.white.opacity(0.88))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func calloutBox(title: String, text: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption.weight(.bold)).foregroundStyle(color)
            Text(text).font(.subheadline).foregroundStyle(.white.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.11), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func deckCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) { content() }
            .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous).strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
            .padding(.horizontal, 2)
    }

    private func swipeHint(_ title: String, targetPage: Int) -> some View {
        Button { withAnimation(Theme.revealSpring) { currentPage = targetPage } } label: {
            HStack(spacing: 4) { Spacer(); Text(title); Image(systemName: "arrow.right") }
                .font(.caption.weight(.medium)).foregroundStyle(.white.opacity(0.45))
        }
        .buttonStyle(.plain)
    }

    private var pageDots: some View {
        HStack(spacing: 6) {
            ForEach(0..<pageCount, id: \.self) { index in
                Button { withAnimation(Theme.revealSpring) { currentPage = index } } label: {
                    Capsule()
                        .fill(index == currentPage ? report.riskLevel.color : Color.white.opacity(0.22))
                        .frame(width: index == currentPage ? 20 : 6, height: 6)
                }
                .buttonStyle(.plain)
            }
        }
        .animation(Theme.revealSpring, value: currentPage)
    }
}
