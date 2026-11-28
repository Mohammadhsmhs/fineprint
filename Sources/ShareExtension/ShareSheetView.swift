import SwiftUI
import UIKit

struct ShareSheetView: View {
    enum ScanPhase: Equatable {
        case scanning
        case loaded(FinePrintReport)
        case failed(String)
    }

    let extensionItems: [Any]?
    let onDismiss: () -> Void

    @State private var phase: ScanPhase = .scanning
    @State private var hasStarted = false
    @State private var reminderDate: Date?
    @State private var reminderError: String?
    @State private var needsReminderSettings = false
    @State private var isScheduling = false
    @State private var copiedCard = false
    @State private var isTracked = false
    @State private var isTracking = false
    @State private var trackError: String?

    private let extractor = ShareInputExtractor()
    private let ocrService: any ImageTextExtractorProtocol = VisionImageExtractor()
    private let analyzer: any TrapAnalyzerProtocol = ResilientTrapAnalyzer()
    private let vault: any VaultStoreProtocol = SharedVaultStore()
    private let subscriptionStore: any SubscriptionStoreProtocol = SharedSubscriptionStore()
    private let reminderService: any ReminderSchedulerProtocol = EventKitReminderService()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    switch phase {
                    case .scanning:
                        ScanningIndicatorView()
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous).strokeBorder(Theme.specularBorder(tint: Theme.electricCrimson), lineWidth: 1))
                            .transition(.opacity)
                    case .loaded(let report):
                        TrapDeckView(report: report).transition(.opacity.combined(with: .scale(scale: 0.96)))
                        actionButtons(for: report).transition(.opacity)
                    case .failed(let message):
                        errorCard(message).transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }
                }
                .animation(Theme.revealSpring, value: phase)
                .padding()
            }
            .padding(20)
            .background { Theme.canvasBackground }
            .navigationTitle("FinePrint")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done", action: onDismiss).fontWeight(.semibold) } }
        }
        .preferredColorScheme(.dark)
        .task {
            guard !hasStarted else { return }
            hasStarted = true
            await runPipeline()
        }
    }

    @ViewBuilder
    private func actionButtons(for report: FinePrintReport) -> some View {
        VStack(spacing: 10) {
            if report.daysUntilCharge > 0 {
                Button { Task { await scheduleReminder(for: report) } } label: {
                    HStack(spacing: 8) {
                        if isScheduling { ProgressView().tint(.white) }
                        else if let reminderDate {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Reminder Set: \(reminderDate.formatted(date: .abbreviated, time: .shortened))")
                        } else {
                            Image(systemName: "bell.badge.fill")
                            Text("Set Cancel Reminder (\(report.daysUntilCharge)d)")
                        }
                    }
                }
                .buttonStyle(PrimaryGradientButtonStyle(
                    gradient: reminderDate == nil ? Theme.brandGradient : Theme.successGradient,
                    glowColor: reminderDate == nil ? Theme.electricCrimson : RiskLevel.low.color
                ))
                .disabled(isScheduling || reminderDate != nil)
            }
            if needsReminderSettings {
                Label("Reminders access is turned off. Open Settings → FinePrint → Reminders, switch it ON, then tap again.", systemImage: "gear.badge.xmark")
                    .font(.footnote).foregroundStyle(RiskLevel.medium.color)
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.specularBorder(tint: RiskLevel.medium.color), lineWidth: 1))
            } else if let reminderError {
                Text(reminderError).font(.caption).foregroundStyle(RiskLevel.high.color).frame(maxWidth: .infinity, alignment: .leading)
            }
            trackButton(for: report)
            if let trackError {
                Text(trackError).font(.caption).foregroundStyle(RiskLevel.high.color).frame(maxWidth: .infinity, alignment: .leading)
            }
            Button { copyCard(for: report) } label: {
                Label(copiedCard ? "Copied 3x Card" : "Copy Shareable Trap Card", systemImage: copiedCard ? "checkmark.circle.fill" : "doc.on.doc.fill")
            }
            .buttonStyle(ObsidianGlassButtonStyle(tint: copiedCard ? RiskLevel.low.color : .white))
        }
    }

    @ViewBuilder
    private func trackButton(for report: FinePrintReport) -> some View {
        let label = Group {
            if isTracking { ProgressView().tint(.white) }
            else { Label(isTracked ? "Tracked in Subscriptions" : "Track Subscription", systemImage: isTracked ? "checkmark.circle.fill" : "plus.circle.fill") }
        }
        if report.daysUntilCharge == 0 {
            Button { Task { await trackSubscription(for: report) } } label: { label }
                .buttonStyle(PrimaryGradientButtonStyle(
                    gradient: isTracked ? Theme.successGradient : Theme.brandGradient,
                    glowColor: isTracked ? RiskLevel.low.color : Theme.electricCrimson
                ))
                .disabled(isTracking || isTracked)
        } else {
            Button { Task { await trackSubscription(for: report) } } label: { label }
                .buttonStyle(ObsidianGlassButtonStyle(tint: isTracked ? RiskLevel.low.color : .white))
                .disabled(isTracking || isTracked)
        }
    }

    private func errorCard(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.circle.fill").font(.largeTitle).foregroundStyle(RiskLevel.medium.color)
            Text("Couldn't Scan This Page").font(.headline.weight(.bold)).foregroundStyle(.white)
            Text(message).font(.subheadline).foregroundStyle(.white.opacity(0.75)).multilineTextAlignment(.center)
            Text("Tip: 1. Tap Buy / Choose Plan on the website first.\n2. Share that checkout page — or take a screenshot of the price popup and share the screenshot.")
                .font(.footnote).foregroundStyle(.white.opacity(0.62)).multilineTextAlignment(.leading)
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .padding(24).frame(maxWidth: .infinity)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous).strokeBorder(Theme.specularBorder(tint: RiskLevel.medium.color), lineWidth: 1))
    }

    private func runPipeline() async {
        do {
            let payload = try await extractor.extractPayload(from: extensionItems)
            let rawText: String
            switch payload {
            case .imageData(let data): rawText = try await ocrService.extractText(from: data)
            case .text(let text): rawText = text
            }
            let report = try await analyzer.analyze(text: rawText)
            let scan = SavedScan(sourceSnippet: String(rawText.prefix(240)), report: report)
            try? await vault.save(scan)
            let existingSubs = (try? await subscriptionStore.loadSubscriptions()) ?? []
            withAnimation(Theme.revealSpring) {
                isTracked = existingSubs.contains { $0.matches(report: report) }
                phase = .loaded(report)
            }
            Haptics.reveal(for: report.riskLevel)
        } catch {
            withAnimation(Theme.revealSpring) { phase = .failed(error.localizedDescription) }
        }
    }

    private func trackSubscription(for report: FinePrintReport) async {
        guard !isTracked else { return }
        isTracking = true; trackError = nil
        defer { isTracking = false }
        do {
            try await subscriptionStore.save(TrackedSubscription.from(report: report))
            withAnimation(Theme.revealSpring) { isTracked = true }
            Haptics.success()
        } catch {
            trackError = error.localizedDescription
        }
    }

    private func scheduleReminder(for report: FinePrintReport) async {
        isScheduling = true; reminderError = nil; needsReminderSettings = false
        defer { isScheduling = false }
        do {
            let date = try await reminderService.scheduleCancelReminder(for: report)
            withAnimation(Theme.revealSpring) { reminderDate = date }
            Haptics.success()
        } catch FinePrintError.reminderPermissionDenied {
            withAnimation(Theme.revealSpring) { needsReminderSettings = true }
        } catch {
            reminderError = error.localizedDescription
        }
    }

    private func copyCard(for report: FinePrintReport) {
        guard let image = TrapCardRenderer.renderImage(for: report) else { return }
        UIPasteboard.general.image = image
        withAnimation(Theme.revealSpring) { copiedCard = true }
        Haptics.success()
    }
}
