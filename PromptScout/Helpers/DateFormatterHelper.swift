import Foundation

enum DateFormatterHelper {

    // ISO-8601 formatter for database storage (UTC)
    private static let dbFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        f.timeZone = TimeZone(identifier: "UTC")
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    // Human-readable formatter for display
    private static let displayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()

    // MARK: - DB Serialisation

    static func dbString(from date: Date) -> String {
        dbFormatter.string(from: date)
    }

    static func date(from string: String) -> Date? {
        dbFormatter.date(from: string)
    }

    // MARK: - Display

    static func displayString(from date: Date) -> String {
        displayFormatter.string(from: date)
    }

    static func relativeString(from date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
