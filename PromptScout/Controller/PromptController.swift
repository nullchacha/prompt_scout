import Foundation
import Combine

/// MVC Controller — owns all business logic, validation, and state.
/// Views observe `prompts`, `searchText`, and `showFavoritesOnly`.
/// All mutations happen on the main thread via @MainActor.
@MainActor
final class PromptController: ObservableObject {

    @Published var prompts: [Prompt] = []
    @Published var searchText: String = ""
    @Published var showFavoritesOnly: Bool = false

    private let db = DatabaseManager.shared
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Init

    init() {
        setupSearch()
        loadAll()
    }

    /// Debounced reactive search — fires 200 ms after either published value changes.
    private func setupSearch() {
        Publishers.CombineLatest($searchText, $showFavoritesOnly)
            .debounce(
                for: .milliseconds(Constants.Search.debounceMilliseconds),
                scheduler: RunLoop.main
            )
            .sink { [weak self] query, favOnly in
                self?.refresh(query: query, favoritesOnly: favOnly)
            }
            .store(in: &cancellables)
    }

    // MARK: - Data loading

    func loadAll() {
        prompts = db.fetchAll()
    }

    private func refresh(query: String, favoritesOnly: Bool) {
        prompts = db.search(query: query, favoritesOnly: favoritesOnly)
    }

    // MARK: - Validation

    /// Returns a user-facing error string, or nil if content is valid.
    func validate(content: String) -> String? {
        content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Prompt content cannot be empty."
            : nil
    }

    // MARK: - Create

    /// Validates, trims, normalises hashtags, and persists a new prompt.
    @discardableResult
    func save(title: String, content: String, hashtags: String) -> Bool {
        guard validate(content: content) == nil else { return false }

        let prompt = Prompt(
            id: 0,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            content: content.trimmingCharacters(in: .whitespacesAndNewlines),
            hashtags: HashtagParser.normalize(hashtags),
            isFavorite: false,
            createdAt: Date(),
            updatedAt: Date()
        )

        guard db.insert(prompt) != nil else { return false }
        refreshCurrent()
        return true
    }

    // MARK: - Update

    @discardableResult
    func update(
        _ prompt: Prompt,
        title: String,
        content: String,
        hashtags: String
    ) -> Bool {
        guard validate(content: content) == nil else { return false }

        var updated = prompt
        updated.title    = title.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.content  = content.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.hashtags = HashtagParser.normalize(hashtags)
        updated.updatedAt = Date()

        guard db.update(updated) else { return false }
        refreshCurrent()
        return true
    }

    // MARK: - Delete

    func delete(_ prompt: Prompt) {
        guard db.delete(id: prompt.id) else { return }
        refreshCurrent()
    }

    // MARK: - Favorite toggle

    func toggleFavorite(_ prompt: Prompt) {
        var updated = prompt
        updated.isFavorite = !prompt.isFavorite
        updated.updatedAt = Date()
        guard db.update(updated) else { return }
        refreshCurrent()
    }

    // MARK: - Clipboard

    func copy(_ prompt: Prompt) {
        ClipboardManager.copy(prompt.content)
    }

    // MARK: - Private

    private func refreshCurrent() {
        refresh(query: searchText, favoritesOnly: showFavoritesOnly)
    }
}
