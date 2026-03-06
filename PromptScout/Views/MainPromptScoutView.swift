import SwiftUI

// MARK: - Sheet routing

/// Type-safe enum representing every sheet the main view can present.
/// Conforming to Identifiable lets SwiftUI use a single `.sheet(item:)` modifier.
private enum ActiveSheet: Identifiable {
    case newPrompt
    case editPrompt(Prompt)
    case viewPrompt(Prompt)

    var id: String {
        switch self {
        case .newPrompt:           return "new"
        case .editPrompt(let p):  return "edit-\(p.id)"
        case .viewPrompt(let p):  return "view-\(p.id)"
        }
    }
}

// MARK: - Main view

/// Root view rendered inside the MenuBarExtra window.
struct MainPromptScoutView: View {

    let onClose: () -> Void

    @EnvironmentObject var controller: PromptController

    @State private var activeSheet: ActiveSheet? = nil
    @State private var pendingDelete: Prompt? = nil
    @State private var showDeleteAlert = false
    @State private var copiedPromptID: Int64? = nil

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            searchBar
            Divider()
            promptList
        }
        .frame(width: Constants.UI.popoverWidth, height: Constants.UI.popoverHeight)
        // Single sheet entry-point — SwiftUI presents the correct content per enum case.
        .sheet(item: $activeSheet) { sheet in
            sheetContent(for: sheet)
        }
        .alert(
            "Delete Prompt",
            isPresented: $showDeleteAlert,
            presenting: pendingDelete
        ) { prompt in
            Button("Delete", role: .destructive) { controller.delete(prompt) }
            Button("Cancel", role: .cancel) {}
        } message: { prompt in
            Text(
                "Permanently delete \"\(prompt.displayTitle)\"? " +
                "This cannot be undone."
            )
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            Label("Prompt Scout", systemImage: "magnifyingglass.circle.fill")
                .font(.headline)
                .foregroundColor(.primary)

            Spacer()

            // Favorites filter toggle
            Button {
                controller.showFavoritesOnly.toggle()
            } label: {
                Image(systemName: controller.showFavoritesOnly ? "star.fill" : "star")
                    .foregroundColor(controller.showFavoritesOnly ? .yellow : .secondary)
                    .font(.system(size: 15))
            }
            .buttonStyle(.plain)
            .help(controller.showFavoritesOnly ? "Show all prompts" : "Show favorites only")

            // New prompt
            Button {
                activeSheet = .newPrompt
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 17))
                    .foregroundColor(.accentColor)
            }
            .buttonStyle(.plain)
            .help("New prompt  ⌘N")
            .keyboardShortcut("n", modifiers: .command)

            // Close popover
            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 17))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .help("Close")
            .keyboardShortcut(.escape, modifiers: [])
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    // MARK: - Search bar

    private var searchBar: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
                .font(.system(size: 13))

            TextField("Search prompts or #hashtags…", text: $controller.searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 13))

            if !controller.searchText.isEmpty {
                Button {
                    controller.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                        .font(.system(size: 13))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: - Prompt list

    @ViewBuilder
    private var promptList: some View {
        let isFiltering = !controller.searchText.isEmpty || controller.showFavoritesOnly

        if controller.prompts.isEmpty {
            EmptyStateView(isFiltering: isFiltering)
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(controller.prompts) { prompt in
                        PromptRowView(
                            prompt: prompt,
                            isCopied: copiedPromptID == prompt.id,
                            onCopy:     { copyWithFeedback(prompt) },
                            onEdit:     { activeSheet = .editPrompt(prompt) },
                            onDelete:   { confirmDelete(prompt) },
                            onFavorite: { controller.toggleFavorite(prompt) },
                            onView:     { activeSheet = .viewPrompt(prompt) }
                        )

                        if prompt.id != controller.prompts.last?.id {
                            Divider().padding(.leading, 14)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Sheet content

    @ViewBuilder
    private func sheetContent(for sheet: ActiveSheet) -> some View {
        switch sheet {
        case .newPrompt:
            PromptEditorView(editingPrompt: nil) { activeSheet = nil }
                .environmentObject(controller)

        case .editPrompt(let prompt):
            PromptEditorView(editingPrompt: prompt) { activeSheet = nil }
                .environmentObject(controller)

        case .viewPrompt(let prompt):
            PromptDetailView(prompt: prompt)
                .environmentObject(controller)
        }
    }

    // MARK: - Actions

    private func copyWithFeedback(_ prompt: Prompt) {
        controller.copy(prompt)
        withAnimation { copiedPromptID = prompt.id }
        DispatchQueue.main.asyncAfter(deadline: .now() + Constants.UI.copyFeedbackDuration) {
            if copiedPromptID == prompt.id { copiedPromptID = nil }
        }
    }

    private func confirmDelete(_ prompt: Prompt) {
        pendingDelete = prompt
        showDeleteAlert = true
    }
}
