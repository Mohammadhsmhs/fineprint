import SwiftUI
import UIKit
import UniformTypeIdentifiers

@MainActor
public enum TrapCardRenderer {
    public static func renderImage(for report: FinePrintReport) -> UIImage? {
        let exportView = VStack(spacing: 12) {
            TrapCardView(report: report, isExportStyle: true)
                .shadow(color: report.riskLevel.color.opacity(0.18), radius: 14, y: 6)

            HStack(spacing: 6) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.caption2.weight(.bold))
                Text("Caught with FinePrint")
                    .font(.caption2.weight(.semibold))
            }
            .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(width: 360)
        .background(Color(.secondarySystemBackground))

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
