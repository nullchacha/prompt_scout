import Foundation

enum Constants {

    enum Database {
        static let fileName = "PromptScout.sqlite"
        static let tableName = "prompts"
        static let directory = "PromptScout"
    }

    enum UI {
        static let popoverWidth: CGFloat = 420
        static let popoverHeight: CGFloat = 580
        static let editorWidth: CGFloat = 500
        static let editorHeight: CGFloat = 470
        static let detailWidth: CGFloat = 520
        static let detailHeight: CGFloat = 420
        static let maxPreviewLength = 120
        static let maxAutoTitleLength = 50
        static let copyFeedbackDuration: Double = 1.5
    }

    enum Search {
        static let debounceMilliseconds: Int = 200
    }
}
