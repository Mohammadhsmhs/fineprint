import SwiftUI

public struct ScanningIndicatorView: View {
    @State private var startDate = Date()
    @State private var stageIndex = 0

    private let stages = [
        "Reading fine print...",
        "Spotting hidden traps..."
    ]

    public init() {}

    public var body: some View {
        VStack(spacing: 18) {
            TimelineView(.animation) { context in
                let elapsed = context.date.timeIntervalSince(startDate)
                let wave = (sin(elapsed * 3.0) + 1.0) * 0.5

                ZStack {
                    Circle()
                        .stroke(Theme.electricIndigo.opacity(0.32 - 0.18 * wave), lineWidth: 1.5)
                        .frame(width: 96, height: 96)
                        .scaleEffect(0.90 + 0.22 * wave)

                    Circle()
                        .fill(Theme.electricCrimson.opacity(0.20))
                        .frame(width: 82, height: 82)
                        .scaleEffect(0.92 + 0.18 * wave)
                        .opacity(0.75 - 0.35 * wave)

                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Theme.surfaceElevated)
                        .frame(width: 64, height: 64)
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(Theme.specularBorder(tint: Theme.electricCrimson), lineWidth: 1.2)
                        )
                        .overlay(alignment: .top) {
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [.clear, Theme.electricCrimson, Theme.electricCoral, .clear],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: 50, height: 3)
                                .shadow(color: Theme.electricCrimson.opacity(0.8), radius: 5)
                                .offset(y: 12 + 38 * wave)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay {
                            Image(systemName: "doc.text.magnifyingglass")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                }
            }

            VStack(spacing: 5) {
                Text(stages[stageIndex])
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                    .id(stageIndex)
                    .transition(.opacity)

                Text("Checking weekly math, trials & renewal clauses")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.62))
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.vertical, 32)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .task {
            startDate = Date()
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.25)) {
                stageIndex = 1
            }
        }
    }
}
