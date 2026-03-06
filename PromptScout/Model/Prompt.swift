import Foundation

/// Core domain model representing a saved prompt.
/// Conforms to Identifiable for SwiftUI list/sheet support,
/// Equatable for change detection, and Hashable for set operations.
struct Prompt: Identifiable, Equatable, Hashable {

    let id: Int64           // SQLite rowid; 0 before first insert
    var title: String
    var content: String
    var hashtags: String    // space-separated raw string, e.g. "#swift #ai"
    var isFavorite: Bool
    let createdAt: Date
    var updatedAt: Date

    // MARK: - Derived

    /// Returns the title if non-empty, otherwise the first N chars of content.
    var displayTitle: String {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else {
            return String(content.trimmingCharacters(in: .whitespacesAndNewlines)
                              .prefix(Constants.UI.maxAutoTitleLength))
        }
        return t
    }

    /// A short excerpt of the content for list-row previews.
    var contentPreview: String {
        String(content.trimmingCharacters(in: .whitespacesAndNewlines)
                   .prefix(Constants.UI.maxPreviewLength))
    }

    /// Parsed array of individual hashtag strings.
    var hashtagList: [String] {
        HashtagParser.parse(from: hashtags)
    }
}
