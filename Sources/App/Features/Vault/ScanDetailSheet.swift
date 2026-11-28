import SwiftUI

struct ScanDetailSheet: View {
    let scan: SavedScan
    @Bindable var viewModel: VaultViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    TrapCardView(report: scan.report)

                    if scan.report.daysUntilCharge > 0 {
                        reminderButton
                    }

                    HStack(spacing: 10) {
                        copyButton

                        ShareLink(
                            item: ShareableTrapCard(report: scan.report),
                            preview: SharePreview(scan.report.headline)
                        ) {
                            Label("Share", systemImage: "square.and.arrow.up")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 13)
                                .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(Theme.specularBorder(), lineWidth: 1)
                                )
                        }
                    }

                    Button(role: .destructive) {
                        Task { await viewModel.deleteScan(scan) }
                    } label: {
                        Label("Delete Scan", systemImage: "trash")
                            .font(.subheadline)
                            .foregroundStyle(RiskLevel.high.color.opacity(0.9))
                    }
                    .padding(.top, 8)
                }
                .padding()
            }
            .background { Theme.canvasBackground }
            .navigationTitle("Trap Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { viewModel.selectedScan = nil }
                        .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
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
                    Text("Set Cancel Reminder (\(scan.report.daysUntilCharge)d)")
                }
            }
        }
        .buttonStyle(
            PrimaryGradientButtonStyle(
                gradient: scheduled == nil ? Theme.brandGradient : Theme.successGradient,
                glowColor: scheduled == nil ? Theme.electricCrimson : RiskLevel.low.color
            )
        )
        .disabled(scheduled != nil)
    }

    private var copyButton: some View {
        let isCopied = viewModel.copiedScanID == scan.id
        return Button {
            viewModel.copyShareCard(for: scan)
        } label: {
            Label(
                isCopied ? "Copied 3x Card" : "Copy 3x Trap Card",
                systemImage: isCopied ? "checkmark.circle.fill" : "doc.on.doc.fill"
            )
        }
        .buttonStyle(ObsidianGlassButtonStyle(tint: isCopied ? RiskLevel.low.color : .white))
    }
}
