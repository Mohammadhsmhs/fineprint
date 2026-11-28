import SwiftUI
import UIKit

struct ScanDetailSheet: View {
    let scan: SavedScan
    @Bindable var viewModel: VaultViewModel
    var subscriptionsViewModel: SubscriptionsViewModel?
    @Environment(\.openURL) private var openURL

    private var isTracked: Bool {
        subscriptionsViewModel?.isTracked(report: scan.report) ?? false
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    TrapDeckView(report: scan.report)

                    if scan.report.daysUntilCharge > 0 {
                        reminderButton
                        if viewModel.needsReminderSettings {
                            Button { openAppSettings() } label: {
                                Label("Open Settings to Enable Reminders", systemImage: "gear")
                            }
                            .buttonStyle(ObsidianGlassButtonStyle(tint: RiskLevel.medium.color))
                        }
                    }

                    if let subscriptionsViewModel {
                        trackButton(using: subscriptionsViewModel)
                    }

                    Button {
                        openOnlineReviews(for: scan.report)
                    } label: {
                        Label("Search Online Reviews", systemImage: "magnifyingglass")
                    }
                    .buttonStyle(ObsidianGlassButtonStyle())
                }
                .padding(20)
            }
            .background { Theme.canvasBackground }
            .navigationTitle(scan.report.serviceName ?? "Scan Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button {
                            viewModel.copyShareCard(for: scan)
                        } label: {
                            Label(viewModel.copiedScanID == scan.id ? "Copied Card" : "Copy 3x Trap Card", systemImage: "doc.on.doc")
                        }
                        ShareLink(item: ShareableTrapCard(report: scan.report), preview: SharePreview(scan.report.headline)) {
                            Label("Share Trap Card", systemImage: "square.and.arrow.up")
                        }
                        Divider()
                        Button(role: .destructive) {
                            Task { await viewModel.deleteScan(scan) }
                        } label: {
                            Label("Delete Scan", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { viewModel.selectedScan = nil }
                        .fontWeight(.semibold)
                }
            }
            .alert("Reminders Access Is Off", isPresented: $viewModel.needsReminderSettings) {
                Button("Open Settings") { openAppSettings() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Turn on Reminders for FinePrint in Settings, then come back and tap Remind Me to Cancel again.")
            }
            .task { await subscriptionsViewModel?.load() }
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func trackButton(using subscriptionsViewModel: SubscriptionsViewModel) -> some View {
        let label = Label(
            isTracked ? "Tracked in Subscriptions" : "Track Subscription",
            systemImage: isTracked ? "checkmark.circle.fill" : "plus.circle.fill"
        )
        if scan.report.daysUntilCharge == 0 {
            Button {
                Task { await subscriptionsViewModel.track(report: scan.report) }
            } label: {
                label
            }
            .buttonStyle(PrimaryGradientButtonStyle(
                gradient: isTracked ? Theme.successGradient : Theme.brandGradient,
                glowColor: isTracked ? RiskLevel.low.color : Theme.electricCrimson
            ))
            .disabled(isTracked)
        } else {
            Button {
                Task { await subscriptionsViewModel.track(report: scan.report) }
            } label: {
                label
            }
            .buttonStyle(ObsidianGlassButtonStyle(tint: isTracked ? RiskLevel.low.color : .white))
            .disabled(isTracked)
        }
    }

    private var reminderButton: some View {
        let scheduled = viewModel.scheduledDates[scan.id]
        return Button {
            Task { await viewModel.scheduleReminder(for: scan) }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: scheduled == nil ? "bell.badge.fill" : "checkmark.circle.fill")
                if let scheduled {
                    Text("Reminder Set: \(scheduled.formatted(date: .abbreviated, time: .shortened))")
                } else {
                    Text("Remind Me to Cancel (\(scan.report.daysUntilCharge)d)")
                }
            }
        }
        .buttonStyle(PrimaryGradientButtonStyle(
            gradient: scheduled == nil ? Theme.brandGradient : Theme.successGradient,
            glowColor: scheduled == nil ? Theme.electricCrimson : RiskLevel.low.color
        ))
        .disabled(scheduled != nil)
    }

    private func openAppSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            openURL(url)
        }
    }

    private func openOnlineReviews(for report: FinePrintReport) {
        let subject = report.serviceName ?? report.headline
        let query = "\(subject) cancel subscription problems reddit trustpilot"
        guard let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://www.google.com/search?q=\(encoded)") else { return }
        openURL(url)
    }
}
