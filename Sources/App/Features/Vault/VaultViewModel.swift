import Foundation
import Observation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

@Observable
@MainActor
final class VaultViewModel {
    private(set) var scans: [SavedScan] = []
    private(set) var isScanning = false
    var errorMessage: String?
    var selectedScan: SavedScan?
    var isShowingPasteSheet = false
    var scheduledDates: [UUID: Date] = [:]
    var copiedScanID: UUID?

    private let vaultStore: any VaultStoreProtocol
    private let analyzer: any TrapAnalyzerProtocol
    private let imageExtractor: any ImageTextExtractorProtocol
    private let reminderScheduler: any ReminderSchedulerProtocol

    init(
        vaultStore: any VaultStoreProtocol,
        analyzer: any TrapAnalyzerProtocol,
        imageExtractor: any ImageTextExtractorProtocol,
        reminderScheduler: any ReminderSchedulerProtocol
    ) {
        self.vaultStore = vaultStore
        self.analyzer = analyzer
        self.imageExtractor = imageExtractor
        self.reminderScheduler = reminderScheduler
    }

    var totalYearlyGBPCaught: Int {
        scans.reduce(0) { $0 + $1.report.estimatedYearlyGBP }
    }

    func loadScans() async {
        do {
            scans = try await vaultStore.loadScans()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func scanImageData(_ data: Data) async {
        await runScan {
            let text = try await self.imageExtractor.extractText(from: data)
            return text
        }
    }

    func scanClipboard() async {
        let pasteboard = UIPasteboard.general

        if pasteboard.hasStrings,
           let raw = pasteboard.string?.trimmingCharacters(in: .whitespacesAndNewlines),
           !raw.isEmpty {
            if let url = URL(string: raw),
               let scheme = url.scheme?.lowercased(),
               scheme == "http" || scheme == "https",
               url.host != nil,
               let fetched = await ShareInputExtractor.fetchWebpageText(from: url) {
                await scanText(fetched)
            } else {
                await scanText(raw)
            }
            return
        }

        if pasteboard.hasURLs,
           let url = pasteboard.url,
           let fetched = await ShareInputExtractor.fetchWebpageText(from: url) {
            await scanText(fetched)
            return
        }

        if pasteboard.hasImages,
           let imageData = pasteboard.data(forPasteboardType: UTType.png.identifier)
            ?? pasteboard.data(forPasteboardType: UTType.jpeg.identifier)
            ?? pasteboard.image?.pngData() {
            await scanImageData(imageData)
            return
        }

        isShowingPasteSheet = true
    }

    func scanText(_ text: String) async {
        await runScan { text }
    }

    func scheduleReminder(for scan: SavedScan) async {
        do {
            let date = try await reminderScheduler.scheduleCancelReminder(for: scan.report)
            withAnimation(Theme.revealSpring) {
                scheduledDates[scan.id] = date
            }
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func copyShareCard(for scan: SavedScan) {
        guard let image = TrapCardRenderer.renderImage(for: scan.report) else { return }
        UIPasteboard.general.image = image
        withAnimation(Theme.revealSpring) {
            copiedScanID = scan.id
        }
        Haptics.success()
    }

    func deleteScan(_ scan: SavedScan) async {
        do {
            try await vaultStore.delete(id: scan.id)
            withAnimation(Theme.revealSpring) {
                scans.removeAll { $0.id == scan.id }
                if selectedScan?.id == scan.id {
                    selectedScan = nil
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func runScan(_ textProvider: () async throws -> String) async {
        guard !isScanning else { return }
        isScanning = true
        errorMessage = nil

        do {
            let text = try await textProvider()
            let report = try await analyzer.analyze(text: text)
            let scan = SavedScan(sourceSnippet: String(text.prefix(240)), report: report)
            try await vaultStore.save(scan)
            let updated = try await vaultStore.loadScans()
            isScanning = false
            withAnimation(Theme.revealSpring) {
                scans = updated
            }
            selectedScan = scan
            Haptics.reveal(for: report.riskLevel)
        } catch {
            isScanning = false
            errorMessage = error.localizedDescription
        }
    }
}
