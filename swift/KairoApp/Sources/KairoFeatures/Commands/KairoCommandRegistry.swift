import Foundation

/// Lookup, filtering, and search facade over `KairoCommandCatalog` for the future Command Bar
/// and Shortcut Settings views.
public enum KairoCommandRegistry {
    /// Returns all catalog commands matching `query` across title, subtitle, category, and keywords,
    /// optionally constrained to specific scopes or a category.
    public static func search(
        query: String,
        scopes: Set<KairoCommandScope>? = nil,
        category: KairoCommandCategory? = nil
    ) -> [KairoCommand] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return KairoCommandCatalog.all.filter { command in
            if let scopes, !scopes.contains(command.scope) {
                return false
            }
            if let category, command.category != category {
                return false
            }
            guard !trimmed.isEmpty else { return true }

            let haystack = [
                command.title,
                command.alternateTitle ?? "",
                command.menuTitle ?? "",
                command.subtitle,
                command.category.title,
            ] + command.keywords

            return haystack.contains { $0.localizedCaseInsensitiveContains(trimmed) }
        }
    }
}
