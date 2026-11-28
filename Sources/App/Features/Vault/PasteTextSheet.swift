import SwiftUI

struct PasteTextSheet: View {
    let onScan: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var isEditorFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("Paste paywall, email, or subscription terms below (or tap Paste — in Simulator, enable Edit → Automatically Sync Pasteboard).")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.65))

                TextEditor(text: $text)
                    .font(.body)
                    .foregroundStyle(.white)
                    .padding(12)
                    .frame(minHeight: 170)
                    .scrollContentBackground(.hidden)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Theme.specularBorder(), lineWidth: 1)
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
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Theme.brandGradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .opacity(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1.0)
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Spacer()
            }
            .padding()
            .background { Theme.canvasBackground }
            .navigationTitle("Paste Fine Print")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear { isEditorFocused = true }
        }
        .preferredColorScheme(.dark)
    }
}
