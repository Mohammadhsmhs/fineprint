import EventKit
import Foundation

public struct EventKitReminderService: ReminderSchedulerProtocol {
    public init() {}

    public func scheduleCancelReminder(for report: FinePrintReport) async throws -> Date {
        guard report.daysUntilCharge > 0 else {
            throw FinePrintError.invalidScheduleTarget
        }

        let store = EKEventStore()
        switch EKEventStore.authorizationStatus(for: .reminder) {
        case .denied, .restricted:
            throw FinePrintError.reminderPermissionDenied
        case .notDetermined:
            let granted = try await store.requestFullAccessToReminders()
            guard granted else { throw FinePrintError.reminderPermissionDenied }
        case .fullAccess, .writeOnly:
            break
        @unknown default:
            let granted = try await store.requestFullAccessToReminders()
            guard granted else { throw FinePrintError.reminderPermissionDenied }
        }

        let leadDays = max(1, report.daysUntilCharge - 2)
        let targetDate = Calendar.current.date(byAdding: .day, value: leadDays, to: Date())
            ?? Date().addingTimeInterval(TimeInterval(leadDays * 86_400))

        let reminder = EKReminder(eventStore: store)
        reminder.title = "Cancel Trial: \(report.headline)"
        reminder.notes = "\(report.trueAnnualCost) — \(report.summary)"
        reminder.calendar = store.defaultCalendarForNewReminders()
        reminder.dueDateComponents = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: targetDate
        )
        reminder.addAlarm(EKAlarm(absoluteDate: targetDate))

        try store.save(reminder, commit: true)
        return targetDate
    }
}
