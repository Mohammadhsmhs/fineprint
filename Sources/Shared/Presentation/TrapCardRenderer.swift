import SwiftUI
import UIKit
import UniformTypeIdentifiers

@MainActor
public enum TrapCardRenderer {
    public static func renderImage(for report: FinePrintReport) -> UIImage? {
        let exportView = VStack(spacing: 14) {
            TrapCardView(report: report, isExportStyle: true)

            HStack(spacing: 6) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(report.riskLevel.color)
                Text("CAUGHT WITH FINEPRINT")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
        .padding(22)
        .frame(width: 360)
        .background {
            ZStack {
                LinearGradient(
                    colors: [Theme.canvasTop, Theme.canvasBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
                RadialGradient(
                    colors: [report.riskLevel.color.opacity(0.24), .clear],
                    center: .center,
                    startRadius: 20,
                    endRadius: 260
                )
            }
        }

        let renderer = ImageRenderer(content: exportView)
        renderer.scale = 3.0
        return renderer.uiImage
    }

    public static func renderPNGData(for report: FinePrintReport) -> Data? {
        renderImage(for: report)?.pngData()
    }
}

public struct ShareableTrapCard: Transferable {
    public let report: FinePrintReport

    public init(report: FinePrintReport) {
        self.report = report
    }

    public static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            let data = await MainActor.run {
                TrapCardRenderer.renderPNGData(for: item.report)
            }
            guard let data else {
                throw FinePrintError.unreadableImage
            }
            return data
        }
    }
}
