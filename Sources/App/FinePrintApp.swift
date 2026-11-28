import SwiftUI

@main
struct FinePrintApp: App {
    @State private var viewModel = VaultViewModel(
        vaultStore: SharedVaultStore(),
        analyzer: ResilientTrapAnalyzer(),
        imageExtractor: VisionImageExtractor(),
        reminderScheduler: EventKitReminderService()
    )

    var body: some Scene {
        WindowGroup {
            VaultHomeView(viewModel: viewModel)
                .preferredColorScheme(.dark)
        }
    }
}
