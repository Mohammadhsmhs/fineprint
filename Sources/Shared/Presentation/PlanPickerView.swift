import SwiftUI

public struct PlanPickerView: View {
    public let plans: [DetectedPlan]
    public let onSelect: (DetectedPlan?) -> Void

    public init(plans: [DetectedPlan], onSelect: @escaping (DetectedPlan?) -> Void) {
        self.plans = plans
        self.onSelect = onSelect
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Which app are you checking?")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                Text("Tap one plan to see its real yearly cost, best deal, and hidden fees.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.65))
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 10) {
                ForEach(plans) { plan in
                    Button {
                        Haptics.lightTap()
                        onSelect(plan)
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(plan.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                    if plan.isBundle {
                                        Text("BUNDLE")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(RiskLevel.low.color)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(RiskLevel.low.color.opacity(0.16), in: Capsule())
                                    }
                                }
                                Text("\(plan.annualDisplay) / year")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.55))
                            }

                            Spacer()

                            Text(plan.priceDisplay)
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(.white.opacity(0.92))

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white.opacity(0.35))
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Theme.specularBorder(), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                Haptics.lightTap()
                onSelect(nil)
            } label: {
                Text("Compare All Plans")
            }
            .buttonStyle(ObsidianGlassButtonStyle())
            .padding(.top, 4)

            Label(
                "Best accuracy: tap Buy on the plan you want first (or screenshot the checkout popup) and share that screen.",
                systemImage: "lightbulb.fill"
            )
            .font(.caption)
            .foregroundStyle(.white.opacity(0.62))
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}
