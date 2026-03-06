import SwiftUI

/// A single row in the prompt list.
/// Action buttons reveal on hover; the full row is tappable to view detail.
struct PromptRowView: View {

    let prompt: Prompt
    let isCopied: Bool
    let onCopy: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onFavorite: () -> Void
    let onView: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            contentColumn
            actionColumn
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(rowBackground)
        .contentShape(Rectangle())
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) { isHovered = hovering }
        }
        .onTapGesture { onView() }
        .contextMenu { contextMenuItems }
    }

    // MARK: - Subviews

    private var contentColumn: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(prompt.displayTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .foregroundColor(.primary)
                Spacer()
                Text(DateFormatterHelper.relativeString(from: prompt.updatedAt))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Text(prompt.contentPreview)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)

            if !prompt.hashtagList.isEmpty {
                hashtagsRow
            }
        }
    }

    private var hashtagsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(prompt.hashtagList, id: \.self) { tag in
                    Text(tag)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.14))
                        .foregroundColor(.accentColor)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }
        }
    }

    private var actionColumn: some View {
        VStack(spacing: 7) {
            // Favorite + Copy: visible on hover or when already active
            actionButton(
                systemImage: prompt.isFavorite ? "star.fill" : "star",
                color: prompt.isFavorite ? .yellow : .secondary,
                visible: isHovered || prompt.isFavorite,
                action: onFavorite
            )
            actionButton(
                systemImage: isCopied ? "checkmark" : "doc.on.doc",
                color: isCopied ? .green : .secondary,
                visible: isHovered || isCopied,
                action: onCopy
            )

            Divider().frame(width: 16)

            // Edit + Delete: always visible so users can find them without hovering
            actionButton(
                systemImage: "pencil.circle.fill",
                color: .accentColor,
                visible: true,
                action: onEdit
            )
            actionButton(
                systemImage: "trash.circle.fill",
                color: .red,
                visible: true,
                action: onDelete
            )
        }
    }

    private func actionButton(
        systemImage: String,
        color: Color,
        visible: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 15))
                .foregroundColor(color)
        }
        .buttonStyle(.plain)
        .opacity(visible ? 1 : 0)
        .animation(.easeInOut(duration: 0.12), value: visible)
    }

    private var rowBackground: some View {
        Rectangle()
            .fill(isHovered ? Color.secondary.opacity(0.09) : Color.clear)
    }

    @ViewBuilder
    private var contextMenuItems: some View {
        Button("Copy Content", action: onCopy)
        Button("Edit", action: onEdit)
        Button(prompt.isFavorite ? "Remove from Favorites" : "Add to Favorites", action: onFavorite)
        Button("View Full Prompt", action: onView)
        Divider()
        Button("Delete", role: .destructive, action: onDelete)
    }
}
