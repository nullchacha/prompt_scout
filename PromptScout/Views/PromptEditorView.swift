import SwiftUI

/// Create-or-edit sheet for a prompt.
/// Validates content on submit; shows inline error on failure.
struct PromptEditorView: View {

    @EnvironmentObject var controller: PromptController

    /// Nil → new prompt; non-nil → editing existing prompt.
    let editingPrompt: Prompt?
    let onDismiss: () -> Void

    @State private var title: String = ""
    @State private var content: String = ""
    @State private var hashtags: String = ""
    @State private var contentError: String? = nil

    @FocusState private var contentFocused: Bool

    private var isEditing: Bool { editingPrompt != nil }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            editorHeader
            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    titleField
                    contentField
                    hashtagsField
                    if !liveHashtags.isEmpty { hashtagPreview }
                }
                .padding(16)
            }
        }
        .frame(width: Constants.UI.editorWidth, height: Constants.UI.editorHeight)
        .onAppear {
            if let p = editingPrompt {
                title = p.title
                content = p.content
                hashtags = p.hashtags
            }
            contentFocused = true
        }
    }

    // MARK: - Subviews

    private var editorHeader: some View {
        HStack {
            Text(isEditing ? "Edit Prompt" : "New Prompt")
                .font(.headline)

            Spacer()

            Button("Cancel", action: onDismiss)
                .keyboardShortcut(.escape, modifiers: [])

            Button(isEditing ? "Update" : "Save") {
                submit()
            }
            .keyboardShortcut(.return, modifiers: .command)
            .buttonStyle(.borderedProminent)
            .disabled(content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var titleField: some View {
        fieldGroup(label: "Title", systemImage: "text.cursor") {
            TextField("Optional — auto-generated from content if blank", text: $title)
                .textFieldStyle(.roundedBorder)
        }
    }

    private var contentField: some View {
        fieldGroup(label: "Content", systemImage: "doc.text", required: true) {
            VStack(alignment: .leading, spacing: 4) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(
                            contentError != nil
                                ? Color.red
                                : Color.secondary.opacity(0.35),
                            lineWidth: 1
                        )

                    TextEditor(text: $content)
                        .frame(minHeight: 140)
                        .padding(5)
                        .focused($contentFocused)
                        .onChange(of: content) { _ in contentError = nil }
                }
                .frame(minHeight: 140)

                if let err = contentError {
                    Label(err, systemImage: "exclamationmark.circle")
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
        }
    }

    private var hashtagsField: some View {
        fieldGroup(label: "Hashtags", systemImage: "number") {
            VStack(alignment: .leading, spacing: 4) {
                TextField("#ai #swift #productivity", text: $hashtags)
                    .textFieldStyle(.roundedBorder)
                Text("Separate tags with spaces. Only #-prefixed words are stored.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var hashtagPreview: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Tag preview")
                .font(.caption2)
                .foregroundColor(.secondary)
            HStack(spacing: 5) {
                ForEach(liveHashtags, id: \.self) { tag in
                    Text(tag)
                        .font(.caption2)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.accentColor.opacity(0.14))
                        .foregroundColor(.accentColor)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }
        }
    }

    // MARK: - Helpers

    private var liveHashtags: [String] {
        HashtagParser.parse(from: hashtags)
    }

    @ViewBuilder
    private func fieldGroup<Content: View>(
        label: String,
        systemImage: String,
        required: Bool = false,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Label(label, systemImage: systemImage)
                    .font(.caption)
                    .foregroundColor(.secondary)
                if required {
                    Text("*").font(.caption).foregroundColor(.red)
                }
            }
            content()
        }
    }

    private func submit() {
        if let err = controller.validate(content: content) {
            contentError = err
            contentFocused = true
            return
        }

        if let prompt = editingPrompt {
            controller.update(prompt, title: title, content: content, hashtags: hashtags)
        } else {
            controller.save(title: title, content: content, hashtags: hashtags)
        }

        onDismiss()
    }
}
