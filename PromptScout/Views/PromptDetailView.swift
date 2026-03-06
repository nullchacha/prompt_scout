import SwiftUI

/// Full-content read-only view for a single prompt.
/// Supports text selection and one-click copy.
struct PromptDetailView: View {

    let prompt: Prompt
    @EnvironmentObject var controller: PromptController
    @Environment(\.dismiss) private var dismiss

    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()

            if !prompt.hashtagList.isEmpty {
                hashtagsBar
                Divider()
            }

            contentArea
            Divider()
            footer
        }
        .frame(width: Constants.UI.detailWidth, height: Constants.UI.detailHeight)
    }

    // MARK: - Subviews

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(prompt.displayTitle)
                    .font(.headline)
                    .lineLimit(2)
                Text("Updated \(DateFormatterHelper.displayString(from: prompt.updatedAt))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            copyButton
            Button("Done") { dismiss() }
                .keyboardShortcut(.escape, modifiers: [])
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var copyButton: some View {
        Button {
            controller.copy(prompt)
            copied = true
            DispatchQueue.main.asyncAfter(deadline: .now() + Constants.UI.copyFeedbackDuration) {
                copied = false
            }
        } label: {
            Label(
                copied ? "Copied!" : "Copy",
                systemImage: copied ? "checkmark.circle.fill" : "doc.on.doc"
            )
            .foregroundColor(copied ? .green : .accentColor)
            .animation(.easeInOut(duration: 0.2), value: copied)
        }
        .buttonStyle(.bordered)
    }

    private var hashtagsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(prompt.hashtagList, id: \.self) { tag in
                    Text(tag)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.accentColor.opacity(0.13))
                        .foregroundColor(.accentColor)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private var contentArea: some View {
        ScrollView {
            Text(prompt.content)
                .font(.body)
                .lineSpacing(4)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
        }
    }

    private var footer: some View {
        HStack {
            Text("Created \(DateFormatterHelper.displayString(from: prompt.createdAt))")
                .font(.caption2)
                .foregroundColor(.secondary)
            Spacer()
            if prompt.isFavorite {
                Label("Favorite", systemImage: "star.fill")
                    .font(.caption2)
                    .foregroundColor(.yellow)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}
