import PhotosUI
import SwiftUI

struct VaultHomeView: View {
    @Bindable var viewModel: VaultViewModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedPhotoItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    heroCard
                    quickActions
                    sampleStrip

                    if viewModel.isScanning {
                        ScanningIndicatorView()
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
                                    .strokeBorder(Theme.specularBorder(tint: Theme.electricCrimson), lineWidth: 1)
                            )
                            .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    }

                    if viewModel.scans.isEmpty && !viewModel.isScanning {
                        emptyState
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(viewModel.scans) { scan in
                                Button {
                                    Haptics.lightTap()
                                    viewModel.needsReminderSettings = false
                                    viewModel.selectedScan = scan
                                } label: {
                                    ScanSummaryRow(scan: scan)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .animation(Theme.revealSpring, value: viewModel.isScanning)
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
            }
            .background { Theme.canvasBackground }
            .navigationTitle("FinePrint")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .task { await viewModel.loadScans() }
            .onAppear { Task { await viewModel.loadScans() } }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active { Task { await viewModel.loadScans() } }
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
            .sheet(item: $viewModel.pendingPlanSelection) { pending in
                NavigationStack {
                    ScrollView {
                        PlanPickerView(plans: pending.plans) { selected in
                            Task { await viewModel.analyzeSelectedPlan(selected) }
                        }.padding()
                    }
                    .background { Theme.canvasBackground }
                    .navigationTitle("Choose an App").navigationBarTitleDisplayMode(.inline)
                    .toolbarColorScheme(.dark, for: .navigationBar)
                    .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Cancel") { viewModel.pendingPlanSelection = nil } } }
                }
                .preferredColorScheme(.dark)
            }
            .alert("FinePrint", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
                Button("OK", role: .cancel) { viewModel.errorMessage = nil }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    private var heroCard: some View {
        let hasExposure = viewModel.totalYearlyGBPCaught > 0
        let glowTint = hasExposure ? Theme.electricCrimson : Theme.electricIndigo
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Total Caught").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.65))
                Spacer()
                Text("\(viewModel.scans.count) \(viewModel.scans.count == 1 ? "scan" : "scans")")
                    .font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.8))
                    .contentTransition(.numericText())
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Color.white.opacity(0.09), in: Capsule())
            }
            Text("£\(viewModel.totalYearlyGBPCaught)")
                .font(.system(size: 46, weight: .heavy, design: .rounded))
                .foregroundStyle(hasExposure ? AnyShapeStyle(Theme.brandGradient) : AnyShapeStyle(Color.white))
                .contentTransition(.numericText())
            Text("in hidden yearly costs").font(.subheadline).foregroundStyle(.white.opacity(0.62))
        }
        .padding(22).frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                Theme.surface
                RadialGradient(colors: [glowTint.opacity(0.28), .clear], center: .topTrailing, startRadius: 10, endRadius: 230)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous).strokeBorder(Theme.specularBorder(tint: glowTint), lineWidth: 1.4))
    }

    private var quickActions: some View {
        HStack(spacing: 12) {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                Label("Scan Photo", systemImage: "photo.on.rectangle.angled")
                    .font(.subheadline.weight(.bold)).lineLimit(1).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.brandGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .shadow(color: Theme.electricCrimson.opacity(0.32), radius: 10, y: 4)
            }
            Button {
                Haptics.lightTap()
                Task { await viewModel.scanClipboard() }
            } label: {
                Label("Paste / Copy", systemImage: "doc.on.clipboard").lineLimit(1)
            }
            .buttonStyle(ObsidianGlassButtonStyle())
        }
    }

    private var sampleStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Try a Demo")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.55))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(AnalysisPrompt.samples) { sample in
                        Button {
                            Haptics.lightTap()
                            Task { await viewModel.scanText(sample.text) }
                        } label: {
                            HStack(spacing: 7) {
                                Circle().fill(sampleDotColor(for: sample.id)).frame(width: 8, height: 8)
                                Text(sample.title).font(.subheadline.weight(.medium)).foregroundStyle(.white).lineLimit(1)
                            }
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(Theme.surfaceElevated, in: Capsule())
                            .overlay(Capsule().strokeBorder(Theme.specularBorder(), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func sampleDotColor(for id: String) -> Color {
        switch id {
        case "adobe-plans", "weekly-trial": return RiskLevel.high.color
        case "black-friday": return RiskLevel.medium.color
        default: return RiskLevel.low.color
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "square.and.arrow.up.circle.fill")
                .font(.system(size: 44))
                .foregroundStyle(Theme.brandGradient)
            Text("Check Any Offer in Seconds")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
            Text("Tap Share → FinePrint on any paywall or webpage, or pick a photo above to see the true yearly cost.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.65))
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous).strokeBorder(Theme.specularBorder(), lineWidth: 1))
    }
}
