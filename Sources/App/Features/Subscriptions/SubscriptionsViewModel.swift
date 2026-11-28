import Foundation
import Observation
import SwiftUI

@Observable
@MainActor
final class SubscriptionsViewModel {
    enum SpendPeriod: String, CaseIterable, Identifiable {
        case monthly = "Monthly"
        case yearly = "Yearly"
        var id: String { rawValue }
    }

    private(set) var subscriptions: [TrackedSubscription] = []
    var selectedPeriod: SpendPeriod = .monthly
    var editingSubscription: TrackedSubscription?
    var isAddingNew = false
    var errorMessage: String?

    private let store: any SubscriptionStoreProtocol

    init(store: any SubscriptionStoreProtocol) {
        self.store = store
    }

    var totalMonthlyGBP: Double {
        subscriptions.reduce(0) { $0 + $1.monthlyCostGBP }
    }

    var totalYearlyGBP: Double {
        subscriptions.reduce(0) { $0 + $1.yearlyCostGBP }
    }

    var heroAmountFormatted: String {
        let total = selectedPeriod == .monthly ? totalMonthlyGBP : totalYearlyGBP
        return String(format: "£%.2f", total)
    }

    func load() async {
        do {
            subscriptions = try await store.loadSubscriptions()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func save(_ subscription: TrackedSubscription) async {
        do {
            try await store.save(subscription)
            let updated = try await store.loadSubscriptions()
            withAnimation(Theme.revealSpring) {
                subscriptions = updated
            }
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func delete(_ subscription: TrackedSubscription) async {
        do {
            try await store.delete(id: subscription.id)
            withAnimation(Theme.revealSpring) {
                subscriptions.removeAll { $0.id == subscription.id }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func isTracked(report: FinePrintReport) -> Bool {
        subscriptions.contains { $0.matches(report: report) }
    }

    func track(report: FinePrintReport) async {
        guard !isTracked(report: report) else { return }
        let subscription = TrackedSubscription.from(report: report)
        await save(subscription)
    }
}
