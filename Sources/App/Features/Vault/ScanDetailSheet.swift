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
                                .padding(.vertical, 4)
                        }
                        .buttonStyle(.bordered)
                    }

                    Button(role: .destructive) {
                        Task { await viewModel.deleteScan(scan) }
                    } label: {
                        Label("Delete Scan", systemImage: "trash")
                            .font(.subheadline)
                    }
                    .padding(.top, 8)
                }
                .padding()
            }
            .navigationTitle("Trap Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { viewModel.selectedScan = nil }
                }
            }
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
                    Text("Set Cancel Reminder (\(scan.report.daysUntilCharge)d)")
                }
            }
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
        .buttonStyle(.borderedProminent)
        .tint(scheduled == nil ? .red : .green)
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
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
        .buttonStyle(.bordered)
        .tint(isCopied ? .green : .primary)
    }
}
