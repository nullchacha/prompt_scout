import Foundation

/// Stateless utility for parsing and normalising hashtags in text.
enum HashtagParser {

    private static let pattern = "#[a-zA-Z0-9_]+"
    private static let regex: NSRegularExpression = {
        // Force-unwrap is safe: the pattern is a compile-time constant.
        try! NSRegularExpression(pattern: pattern)
    }()

    // MARK: - Public API

    /// Extracts all `#word` tokens from a free-form string.
    /// Returns an array preserving order of appearance, with duplicates retained.
    static func parse(from text: String) -> [String] {
        let nsText = text as NSString
        let range = NSRange(location: 0, length: nsText.length)
        return regex.matches(in: text, range: range).map { match in
            nsText.substring(with: match.range)
        }
    }

    /// Parses `text`, deduplicates, lowercases, and returns a canonical
    /// space-separated string suitable for storage.
    static func normalize(_ text: String) -> String {
        var seen = Set<String>()
        return parse(from: text)
            .map { $0.lowercased() }
            .filter { seen.insert($0).inserted }
            .joined(separator: " ")
    }

    /// Case-insensitive check: does `hashtag` appear in `text`?
    static func contains(_ hashtag: String, in text: String) -> Bool {
        parse(from: text).contains { $0.lowercased() == hashtag.lowercased() }
    }
}
