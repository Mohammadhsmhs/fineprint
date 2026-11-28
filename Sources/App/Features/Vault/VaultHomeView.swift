import PhotosUI
import SwiftUI

struct VaultHomeView: View {
    @Bindable var viewModel: VaultViewModel
    var subscriptionsViewModel: SubscriptionsViewModel?
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedPhotoItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    heroHeader
                    quickActions

                    if viewModel.isScanning {
                        ScanningIndicatorView()
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
                            .transition(.opacity)
                    }

                    if viewModel.scans.isEmpty && !viewModel.isScanning {
                        emptyState
                    } else if !viewModel.scans.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Recent")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.5))

                            LazyVStack(spacing: 10) {
                                ForEach(viewModel.scans) { scan in
                                    ScanSummaryRow(
                                        scan: scan,
                                        isTracked: subscriptionsViewModel?.isTracked(report: scan.report) ?? false,
                                        onSelect: {
                                            Haptics.lightTap()
                                            viewModel.needsReminderSettings = false
                                            viewModel.selectedScan = scan
                                        },
                                        onTrack: subscriptionsViewModel.map { subsVM in
                                            { Task { await subsVM.track(report: scan.report) } }
                                        }
                                    )
                                }
                            }
                        }
                    }
                }
                .animation(Theme.revealSpring, value: viewModel.isScanning)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background { Theme.canvasBackground }
            .navigationTitle("FinePrint")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("Demos") {
                        ForEach(AnalysisPrompt.samples) { sample in
                            Button(sample.title) {
                                Haptics.lightTap()
                                Task { await viewModel.scanText(sample.text) }
                            }
                        }
                    }
                    .font(.subheadline.weight(.medium))
                }
            }
            .task {
                await viewModel.loadScans()
                await subscriptionsViewModel?.load()
            }
            .onAppear {
                Task {
                    await viewModel.loadScans()
                    await subscriptionsViewModel?.load()
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    Task {
                        await viewModel.loadScans()
                        await subscriptionsViewModel?.load()
                    }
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
                ScanDetailSheet(scan: scan, viewModel: viewModel, subscriptionsViewModel: subscriptionsViewModel)
            }
            .sheet(isPresented: $viewModel.isShowingPasteSheet) {
                PasteTextSheet { pastedText in
                    Task { await viewModel.scanText(pastedText) }
                }
            }
            .alert("FinePrint", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
                Button("OK", role: .cancel) { viewModel.errorMessage = nil }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    private var heroHeader: some View {
        let hasExposure = viewModel.totalYearlyGBPCaught > 0
        return VStack(alignment: .leading, spacing: 6) {
            Text("£\(viewModel.totalYearlyGBPCaught)")
                .font(.system(size: 52, weight: .heavy, design: .rounded))
                .foregroundStyle(hasExposure ? AnyShapeStyle(Theme.brandGradient) : AnyShapeStyle(Color.white))
                .contentTransition(.numericText())

            Text("hidden yearly costs caught across \(viewModel.scans.count) \(viewModel.scans.count == 1 ? "scan" : "scans")")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.6))
        }
        .padding(.top, 8)
    }

    private var quickActions: some View {
        HStack(spacing: 12) {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                Label("Scan Screenshot", systemImage: "photo")
                    .font(.subheadline.weight(.bold)).lineLimit(1).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.brandGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            Button {
                Haptics.lightTap()
                Task { await viewModel.scanClipboard() }
            } label: {
                Label("Paste or Link", systemImage: "doc.on.clipboard").lineLimit(1)
            }
            .buttonStyle(ObsidianGlassButtonStyle())
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("How it works")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
            Text("Open any subscription checkout page or screenshot, tap Share → FinePrint, and see the real yearly cost and cancel traps before paying.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.62))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
