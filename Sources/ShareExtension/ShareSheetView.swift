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
    @State private var isScheduling = false
    @State private var copiedCard = false

    private let extractor = ShareInputExtractor()
    private let ocrService: any ImageTextExtractorProtocol = VisionImageExtractor()
    private let analyzer: any TrapAnalyzerProtocol = ResilientTrapAnalyzer()
    private let vault: any VaultStoreProtocol = SharedVaultStore()
    private let reminderService: any ReminderSchedulerProtocol = EventKitReminderService()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    switch phase {
                    case .scanning:
                        ScanningIndicatorView()
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
                                    .strokeBorder(Theme.specularBorder(tint: Theme.electricCrimson), lineWidth: 1)
                            )
                            .transition(.opacity)
                    case .loaded(let report):
                        TrapCardView(report: report)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                        actionButtons(for: report)
                            .transition(.opacity)
                    case .failed(let message):
                        errorCard(message)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }
                }
                .animation(Theme.revealSpring, value: phase)
                .padding()
            }
            .background { Theme.canvasBackground }
            .navigationTitle("FinePrint")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done", action: onDismiss)
                        .fontWeight(.semibold)
                }
            }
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
                Button {
                    Task { await scheduleReminder(for: report) }
                } label: {
                    HStack(spacing: 8) {
                        if isScheduling {
                            ProgressView().tint(.white)
                        } else if let reminderDate {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Reminder Set: \(reminderDate.formatted(date: .abbreviated, time: .shortened))")
                        } else {
                            Image(systemName: "bell.badge.fill")
                            Text("Set Cancel Reminder (\(report.daysUntilCharge)d)")
                        }
                    }
                }
                .buttonStyle(
                    PrimaryGradientButtonStyle(
                        gradient: reminderDate == nil ? Theme.brandGradient : Theme.successGradient,
                        glowColor: reminderDate == nil ? Theme.electricCrimson : RiskLevel.low.color
                    )
                )
                .disabled(isScheduling || reminderDate != nil)
            }

            if let reminderError {
                Text(reminderError)
                    .font(.caption)
                    .foregroundStyle(RiskLevel.high.color)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button {
                copyCard(for: report)
            } label: {
                Label(
                    copiedCard ? "Copied 3x Card" : "Copy Shareable Trap Card",
                    systemImage: copiedCard ? "checkmark.circle.fill" : "doc.on.doc.fill"
                )
            }
            .buttonStyle(ObsidianGlassButtonStyle(tint: copiedCard ? RiskLevel.low.color : .white))
        }
    }

    private func errorCard(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.largeTitle)
                .foregroundStyle(RiskLevel.medium.color)
            Text("Couldn't Scan Item")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.68))
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
                .strokeBorder(Theme.specularBorder(tint: RiskLevel.medium.color), lineWidth: 1)
        )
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

            withAnimation(Theme.revealSpring) { phase = .loaded(report) }
            Haptics.reveal(for: report.riskLevel)
        } catch {
            withAnimation(Theme.revealSpring) { phase = .failed(error.localizedDescription) }
        }
    }

    private func scheduleReminder(for report: FinePrintReport) async {
        isScheduling = true
        reminderError = nil
        defer { isScheduling = false }
        do {
            let date = try await reminderService.scheduleCancelReminder(for: report)
            withAnimation(Theme.revealSpring) { reminderDate = date }
            Haptics.success()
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
