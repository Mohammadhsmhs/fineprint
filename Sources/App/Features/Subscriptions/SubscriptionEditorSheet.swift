import SwiftUI

struct SubscriptionEditorSheet: View {
    let existing: TrackedSubscription?
    let onSave: (TrackedSubscription) -> Void
    let onDelete: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var priceText: String
    @State private var billingCycle: BillingCycle
    @State private var nextBillingDate: Date
    @State private var notes: String

    init(
        existing: TrackedSubscription? = nil,
        onSave: @escaping (TrackedSubscription) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.existing = existing
        self.onSave = onSave
        self.onDelete = onDelete
        _name = State(initialValue: existing?.name ?? "")
        _priceText = State(initialValue: existing.map { String(format: "%.2f", $0.priceGBP) } ?? "")
        _billingCycle = State(initialValue: existing?.billingCycle ?? .monthly)
        _nextBillingDate = State(initialValue: existing?.nextBillingDate ?? (Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date()))
        _notes = State(initialValue: existing?.notes ?? "")
    }

    private var parsedPrice: Double {
        Double(priceText.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    }

    private var previewSubscription: TrackedSubscription {
        TrackedSubscription(
            id: existing?.id ?? UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            priceGBP: parsedPrice,
            billingCycle: billingCycle,
            nextBillingDate: nextBillingDate,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: existing?.createdAt ?? Date()
        )
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsedPrice > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Subscription") {
                    TextField("Name (e.g. Spotify, iCloud+)", text: $name)
                    TextField("Price (£)", text: $priceText)
                        .keyboardType(.decimalPad)
                    Picker("Billing Cycle", selection: $billingCycle) {
                        ForEach(BillingCycle.allCases) { cycle in
                            Text(cycle.displayName).tag(cycle)
                        }
                    }
                    DatePicker("Next Renewal", selection: $nextBillingDate, displayedComponents: .date)
                }

                if parsedPrice > 0 {
                    Section("Cost Breakdown") {
                        LabeledContent("Monthly Equivalent", value: String(format: "£%.2f / mo", previewSubscription.monthlyCostGBP))
                        LabeledContent("Yearly Total", value: String(format: "£%.2f / yr", previewSubscription.yearlyCostGBP))
                    }
                }

                Section("Notes") {
                    TextField("Optional cancel note", text: $notes, axis: .vertical)
                }

                if let onDelete {
                    Section {
                        Button("Delete Subscription", role: .destructive) {
                            dismiss()
                            onDelete()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background { Theme.canvasBackground }
            .navigationTitle(existing == nil ? "Add Subscription" : "Edit Subscription")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        onSave(previewSubscription)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
