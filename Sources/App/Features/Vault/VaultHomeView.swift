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
        let hasExposure = viewModel.totalYearlyGBPCaught > 0
        let glowTint = hasExposure ? Theme.electricCrimson : Theme.electricIndigo

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("FINEPRINT VAULT", systemImage: "shield.lefthalf.filled")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundStyle(.white.opacity(0.70))
                Spacer()
                Text("\(viewModel.scans.count) \(viewModel.scans.count == 1 ? "SCAN" : "SCANS")")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.85))
                    .contentTransition(.numericText())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.09), in: Capsule())
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("£\(viewModel.totalYearlyGBPCaught)")
                    .font(.system(size: 42, weight: .heavy, design: .rounded))
                    .foregroundStyle(hasExposure ? AnyShapeStyle(Theme.brandGradient) : AnyShapeStyle(Color.white))
                    .contentTransition(.numericText())
                Text("/ year exposed")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.58))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                Theme.surface
                RadialGradient(colors: [glowTint.opacity(0.30), .clear], center: .topTrailing, startRadius: 10, endRadius: 240)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
                .strokeBorder(Theme.specularBorder(tint: glowTint), lineWidth: 1.4)
        )
        .shadow(color: glowTint.opacity(0.18), radius: 16, y: 8)
    }

    private var quickActions: some View {
        HStack(spacing: 10) {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                Label("Scan Photo", systemImage: "photo.on.rectangle.angled")
                    .font(.subheadline.weight(.bold))
                    .lineLimit(1)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Theme.brandGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .shadow(color: Theme.electricCrimson.opacity(0.32), radius: 10, y: 4)
            }
            Button {
                Haptics.lightTap()
                Task { await viewModel.scanClipboard() }
            } label: {
                Label("Clipboard", systemImage: "doc.on.clipboard")
                    .lineLimit(1)
            }
            .buttonStyle(ObsidianGlassButtonStyle())
        }
    }

    private var sampleStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("INSTANT DEMOS")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundStyle(.white.opacity(0.45))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(AnalysisPrompt.samples) { sample in
                        Button {
                            Haptics.lightTap()
                            Task { await viewModel.scanText(sample.text) }
                        } label: {
                            HStack(spacing: 7) {
                                Circle()
                                    .fill(sampleDotColor(for: sample.id))
                                    .frame(width: 7, height: 7)
                                Text(sample.title)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.92))
                                    .lineLimit(1)
                            }
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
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
        case "weekly-trial": return RiskLevel.high.color
        case "gym-notice": return RiskLevel.medium.color
        default: return RiskLevel.low.color
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "square.and.arrow.up.circle.fill")
                .font(.system(size: 44))
                .foregroundStyle(Theme.brandGradient)
            Text("Spot Traps in One Tap")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
            Text("Screenshot any paywall or open a page in Safari, tap Share → FinePrint, and reveal the true annual cost before you subscribe.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.65))
                .multilineTextAlignment(.center)
        }
        .padding(26)
        .frame(maxWidth: .infinity)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
                .strokeBorder(Theme.specularBorder(), lineWidth: 1)
        )
    }
}
