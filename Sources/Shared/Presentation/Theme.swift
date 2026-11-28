import SwiftUI
import UIKit

public enum Theme {
    public static let cardCornerRadius: CGFloat = 22
    public static let cardBorderWidth: CGFloat = 1.5
    public static let revealSpring: Animation = .spring(response: 0.42, dampingFraction: 0.82)

    public static let canvasTop = Color(red: 0.043, green: 0.055, blue: 0.090)
    public static let canvasBottom = Color(red: 0.024, green: 0.031, blue: 0.055)
    public static let surface = Color(red: 0.075, green: 0.094, blue: 0.149)
    public static let surfaceElevated = Color(red: 0.102, green: 0.129, blue: 0.200)
    public static let hairline = Color.white.opacity(0.12)
    public static let electricIndigo = Color(red: 0.310, green: 0.275, blue: 0.898)
    public static let electricCrimson = Color(red: 1.000, green: 0.176, blue: 0.333)
    public static let electricCoral = Color(red: 1.000, green: 0.420, blue: 0.290)

    public static var brandGradient: LinearGradient {
        LinearGradient(
            colors: [electricCrimson, electricCoral],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    public static var successGradient: LinearGradient {
        LinearGradient(
            colors: [Color(red: 0.000, green: 0.898, blue: 0.627), Color(red: 0.000, green: 0.761, blue: 1.000)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    public static func specularBorder(tint: Color = .white) -> LinearGradient {
        LinearGradient(
            colors: [tint.opacity(0.32), tint.opacity(0.08)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    @ViewBuilder
    public static var canvasBackground: some View {
        ZStack {
            LinearGradient(
                colors: [canvasTop, canvasBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [electricIndigo.opacity(0.24), .clear],
                center: .topLeading,
                startRadius: 20,
                endRadius: 340
            )
            RadialGradient(
                colors: [electricCrimson.opacity(0.16), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 300
            )
        }
        .ignoresSafeArea()
    }
}

public extension RiskLevel {
    var color: Color {
        switch self {
        case .high: return Color(red: 1.000, green: 0.200, blue: 0.345)
        case .medium: return Color(red: 1.000, green: 0.690, blue: 0.125)
        case .low: return Color(red: 0.000, green: 0.898, blue: 0.627)
        }
    }

    var secondaryColor: Color {
        switch self {
        case .high: return Color(red: 1.000, green: 0.420, blue: 0.290)
        case .medium: return Color(red: 1.000, green: 0.478, blue: 0.102)
        case .low: return Color(red: 0.000, green: 0.761, blue: 1.000)
        }
    }

    var gradient: LinearGradient {
        LinearGradient(colors: [color, secondaryColor], startPoint: .leading, endPoint: .trailing)
    }

    var badgeTitle: String {
        switch self {
        case .high: return "HIGH RISK TRAP"
        case .medium: return "CHECK TERMS"
        case .low: return "LOOKS FAIR"
        }
    }

    var symbolName: String {
        switch self {
        case .high: return "exclamationmark.triangle.fill"
        case .medium: return "eye.trianglebadge.exclamationmark.fill"
        case .low: return "checkmark.seal.fill"
        }
    }

    var ambientGlow: RadialGradient {
        RadialGradient(
            colors: [color.opacity(0.26), color.opacity(0.05), .clear],
            center: .topLeading,
            startRadius: 10,
            endRadius: 270
        )
    }
}

@MainActor
public enum Haptics {
    public static func reveal(for risk: RiskLevel) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        switch risk {
        case .high:
            generator.notificationOccurred(.warning)
        case .medium:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .low:
            generator.notificationOccurred(.success)
        }
    }

    public static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
    }

    public static func lightTap() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
    }
}

public struct PrimaryGradientButtonStyle: ButtonStyle {
    private let gradient: LinearGradient
    private let glowColor: Color

    public init(gradient: LinearGradient = Theme.brandGradient, glowColor: Color = Theme.electricCrimson) {
        self.gradient = gradient
        self.glowColor = glowColor
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: glowColor.opacity(0.32), radius: 10, y: 4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

public struct ObsidianGlassButtonStyle: ButtonStyle {
    private let tint: Color

    public init(tint: Color = .white) {
        self.tint = tint
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint == .white ? Color.white : tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Theme.specularBorder(tint: tint), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
