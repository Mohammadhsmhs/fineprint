import SwiftUI

struct SubscriptionsView: View {
    @Bindable var viewModel: SubscriptionsViewModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    spendHero

                    if viewModel.subscriptions.isEmpty {
                        emptyState
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(viewModel.subscriptions) { sub in
                                Button {
                                    Haptics.lightTap()
                                    viewModel.editingSubscription = sub
                                } label: {
                                    subscriptionRow(sub)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background { Theme.canvasBackground }
            .navigationTitle("Subscriptions")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.lightTap()
                        viewModel.isAddingNew = true
                    } label: {
                        Image(systemName: "plus")
                            .fontWeight(.semibold)
                    }
                }
            }
            .task { await viewModel.load() }
            .onAppear { Task { await viewModel.load() } }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active { Task { await viewModel.load() } }
            }
            .sheet(isPresented: $viewModel.isAddingNew) {
                SubscriptionEditorSheet { created in
                    Task { await viewModel.save(created) }
                }
            }
            .sheet(item: $viewModel.editingSubscription) { sub in
                SubscriptionEditorSheet(
                    existing: sub,
                    onSave: { updated in Task { await viewModel.save(updated) } },
                    onDelete: { Task { await viewModel.delete(sub) } }
                )
            }
            .alert("FinePrint", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
                Button("OK", role: .cancel) { viewModel.errorMessage = nil }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    private var spendHero: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("Period", selection: $viewModel.selectedPeriod) {
                ForEach(SubscriptionsViewModel.SpendPeriod.allCases) { period in
                    Text(period.rawValue).tag(period)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.heroAmountFormatted)
                    .font(.system(size: 50, weight: .heavy, design: .rounded))
                    .foregroundStyle(viewModel.subscriptions.isEmpty ? AnyShapeStyle(Color.white) : AnyShapeStyle(Theme.brandGradient))
                    .contentTransition(.numericText())

                Text(summarySubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .padding(.top, 4)
    }

    private var summarySubtitle: String {
        let count = viewModel.subscriptions.count
        let suffix = count == 1 ? "subscription" : "subscriptions"
        if viewModel.selectedPeriod == .monthly {
            return String(format: "per month · £%.2f/yr across %d %@", viewModel.totalYearlyGBP, count, suffix)
        }
        return String(format: "per year · £%.2f/mo across %d %@", viewModel.totalMonthlyGBP, count, suffix)
    }

    private func subscriptionRow(_ sub: TrackedSubscription) -> some View {
        let displayAmount = viewModel.selectedPeriod == .monthly ? sub.monthlyCostGBP : sub.yearlyCostGBP
        let unit = viewModel.selectedPeriod == .monthly ? "mo" : "yr"
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(sub.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("\(sub.billingCycle.displayName) · renews in \(sub.daysUntilRenewal)d")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
            }
            Spacer(minLength: 10)
            Text(String(format: "£%.2f/%@", displayAmount, unit))
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(.white.opacity(0.9))
            Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Track what you pay")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
            Text("Tap + to add a subscription, or tap Track Subscription after scanning any offer to see your real monthly and yearly spend.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.62))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
