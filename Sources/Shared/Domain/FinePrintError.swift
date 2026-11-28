import Foundation

public enum FinePrintError: Error, LocalizedError, Sendable, Equatable {
    case emptyInput
    case unsupportedShareItem
    case unreadableImage
    case noTextFoundInImage
    case analyzerUnavailable
    case reminderPermissionDenied
    case invalidScheduleTarget
    case networkFailure(String)

    public var errorDescription: String? {
        switch self {
        case .emptyInput:
            return "No text was found to analyze."
        case .unsupportedShareItem:
            return "Share a screenshot or subscription text to scan."
        case .unreadableImage:
            return "That image could not be decoded safely."
        case .noTextFoundInImage:
            return "No readable fine print was detected in that image."
        case .analyzerUnavailable:
            return "This analyzer is unavailable on the current device."
        case .reminderPermissionDenied:
            return "Reminders access is off. Turn it on in Settings → FinePrint → Reminders."
        case .invalidScheduleTarget:
            return "No upcoming trial charge date was detected."
        case .networkFailure(let message):
            return message
        }
    }
}
