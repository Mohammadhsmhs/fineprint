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
                        .fill(Color.red.opacity(0.14))
                        .frame(width: 84, height: 84)
                        .scaleEffect(0.92 + 0.22 * wave)
                        .opacity(0.75 - 0.4 * wave)

                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(.regularMaterial)
                        .frame(width: 64, height: 64)
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                        )
                        .overlay(alignment: .top) {
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [.clear, .red, .clear],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: 48, height: 2.5)
                                .offset(y: 12 + 38 * wave)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay {
                            Image(systemName: "doc.text.magnifyingglass")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(.primary)
                        }
                }
            }

            VStack(spacing: 4) {
                Text(stages[stageIndex])
                    .font(.headline)
                    .id(stageIndex)
                    .transition(.opacity)

                Text("Checking weekly math, trials & renewal clauses")
                    .font(.caption)
                    .foregroundStyle(.secondary)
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
