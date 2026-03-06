import SwiftUI

/// Shown when the prompt list is empty — either on first launch or no search results.
struct EmptyStateView: View {

    let isFiltering: Bool   // true when search text or favorites filter is active

    var body: some View {
        VStack(spacing: 14) {
            Spacer()

            Image(systemName: isFiltering ? "magnifyingglass" : "tray")
                .font(.system(size: 44, weight: .light))
                .foregroundColor(.secondary.opacity(0.45))

            VStack(spacing: 5) {
                Text(isFiltering ? "No results found" : "No prompts yet")
                    .font(.headline)
                    .foregroundColor(.secondary)

                Text(
                    isFiltering
                        ? "Try different keywords or clear your filters."
                        : "Tap \"+\" above to save your first prompt."
                )
                .font(.caption)
                .foregroundColor(.secondary.opacity(0.75))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
