import SwiftUI

struct PasteTextSheet: View {
    let onScan: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var isEditorFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("Paste paywall, email, or subscription terms below (or tap Paste — in Simulator, use Edit → Automatically Sync Pasteboard).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                TextEditor(text: $text)
                    .font(.body)
                    .padding(10)
                    .frame(minHeight: 170)
                    .scrollContentBackground(.hidden)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
                    )
                    .focused($isEditorFocused)

                HStack(spacing: 10) {
                    PasteButton(payloadType: String.self) { strings in
                        if let pasted = strings.first(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                            text = pasted
                        }
                    }
                    .labelStyle(.titleAndIcon)

                    Spacer()

                    Button {
                        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        dismiss()
                        onScan(trimmed)
                    } label: {
                        Label("Scan Fine Print", systemImage: "doc.text.magnifyingglass")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Spacer()
            }
            .padding()
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Paste Fine Print")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear { isEditorFocused = true }
        }
    }
}
