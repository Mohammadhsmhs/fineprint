import Foundation
import ImageIO
import Vision

public struct VisionImageExtractor: ImageTextExtractorProtocol {
    private let maxPixelSize: Int

    public init(maxPixelSize: Int = 1600) {
        self.maxPixelSize = maxPixelSize
    }

    public func extractText(from imageData: Data) async throws -> String {
        let limit = maxPixelSize
        return try await Task.detached(priority: .userInitiated) {
            guard let cgImage = Self.downsampleCGImage(from: imageData, maxPixelSize: limit) else {
                throw FinePrintError.unreadableImage
            }

            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try handler.perform([request])

            let lines = (request.results ?? [])
                .compactMap { $0.topCandidates(1).first?.string }
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }

            let text = lines.joined(separator: "\n")
            guard !text.isEmpty else {
                throw FinePrintError.noTextFoundInImage
            }
            return text
        }.value
    }

    private static func downsampleCGImage(from data: Data, maxPixelSize: Int) -> CGImage? {
        let sourceOptions: [CFString: Any] = [
            kCGImageSourceShouldCache: false
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions as CFDictionary) else {
            return nil
        }

        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCache: false,
            kCGImageSourceShouldCacheImmediately: false
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary)
    }
}
