import PhotosUI
import SwiftUI

struct VaultHomeView: View {
    @Bindable var viewModel: VaultViewModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedPhotoItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    heroCard
                    quickActions

                    if viewModel.isScanning {
                        ScanningIndicatorView()
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
                            .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    }

                    if viewModel.scans.isEmpty && !viewModel.isScanning {
                        emptyState
                    } else {
                        LazyVStack(spacing: 14) {
                            ForEach(viewModel.scans) { scan in
                                Button {
                                    Haptics.lightTap()
                                    viewModel.selectedScan = scan
                                } label: {
                                    TrapCardView(report: scan.report)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .animation(Theme.revealSpring, value: viewModel.isScanning)
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("FinePrint")
            .task { await viewModel.loadScans() }
            .onAppear { Task { await viewModel.loadScans() } }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    Task { await viewModel.loadScans() }
                }
            }
            .onChange(of: selectedPhotoItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        await viewModel.scanImageData(data)
                    }
                    selectedPhotoItem = nil
                }
            }
            .sheet(item: $viewModel.selectedScan) { scan in
                ScanDetailSheet(scan: scan, viewModel: viewModel)
            }
            .sheet(isPresented: $viewModel.isShowingPasteSheet) {
                PasteTextSheet { pastedText in
                    Task { await viewModel.scanText(pastedText) }
                }
            }
            .alert("FinePrint", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { viewModel.errorMessage = nil }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    private var heroCard: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("TRAPS CAUGHT (£/YR)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .tracking(0.6)

                Text("£\(viewModel.totalYearlyGBPCaught)")
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .foregroundStyle(viewModel.totalYearlyGBPCaught > 0 ? .red : .primary)
                    .contentTransition(.numericText())
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("\(viewModel.scans.count)")
                    .font(.title2.weight(.bold).monospacedDigit())
                    .contentTransition(.numericText())
                Text(viewModel.scans.count == 1 ? "Scan" : "Scans")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(18)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    private var quickActions: some View {
        HStack(spacing: 10) {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                Label("Scan Photo", systemImage: "photo.on.rectangle")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)

            Button {
                Task { await viewModel.scanClipboard() }
            } label: {
                Label("Clipboard", systemImage: "doc.on.clipboard")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)

            Menu {
                ForEach(AnalysisPrompt.samples) { sample in
                    Button(sample.title) {
                        Task { await viewModel.scanText(sample.text) }
                    }
                }
            } label: {
                Label("Try Sample", systemImage: "sparkles")
                    .font(.subheadline.weight(.semibold))
                    .padding(.vertical, 10)
                    .padding(.horizontal, 10)
            }
            .buttonStyle(.bordered)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "square.and.arrow.up.circle.fill")
                .font(.system(size: 44))
                .foregroundStyle(.red)

            Text("Spot Traps in One Tap")
                .font(.headline)

            Text("Screenshot any paywall or select terms in Safari, tap Share → FinePrint, and reveal the true annual cost before you subscribe.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(26)
        .frame(maxWidth: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
    }
}
