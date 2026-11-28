import SwiftUI
import UIKit

public enum Theme {
    public static let cardCornerRadius: CGFloat = 22
    public static let cardBorderWidth: CGFloat = 1.5
    public static let revealSpring: Animation = .spring(response: 0.42, dampingFraction: 0.82)
}

public extension RiskLevel {
    var color: Color {
        switch self {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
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
            colors: [color.opacity(0.22), color.opacity(0.04), .clear],
            center: .topLeading,
            startRadius: 12,
            endRadius: 280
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
