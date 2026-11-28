import SwiftUI

@main
struct FinePrintApp: App {
    @State private var vaultViewModel = VaultViewModel(
        vaultStore: SharedVaultStore(),
        analyzer: ResilientTrapAnalyzer(),
        imageExtractor: VisionImageExtractor(),
        reminderScheduler: EventKitReminderService()
    )

    @State private var subscriptionsViewModel = SubscriptionsViewModel(
        store: SharedSubscriptionStore()
    )

    var body: some Scene {
        WindowGroup {
            TabView {
                VaultHomeView(viewModel: vaultViewModel, subscriptionsViewModel: subscriptionsViewModel)
                    .tabItem {
                        Label("Scan", systemImage: "doc.text.magnifyingglass")
                    }

                SubscriptionsView(viewModel: subscriptionsViewModel)
                    .tabItem {
                        Label("Subscriptions", systemImage: "creditcard")
                    }
            }
            .tint(Theme.electricCrimson)
            .preferredColorScheme(.dark)
        }
    }
}
