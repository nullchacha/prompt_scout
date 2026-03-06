import AppKit

/// Thin wrapper around NSPasteboard for clipboard operations.
enum ClipboardManager {

    /// Copies `text` to the system clipboard, replacing any existing contents.
    static func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    /// Returns the current string on the clipboard, if any.
    static func paste() -> String? {
        NSPasteboard.general.string(forType: .string)
    }
}
