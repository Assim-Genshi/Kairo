import Foundation

/// Domain-agnostic display item rendered inside `KairoCommandBarView`.
public struct KairoCommandBarItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let categoryTitle: String?
    public let icon: KairoIcon
    public let shortcutDisplay: String?
    public let isEnabled: Bool

    public init(
        id: String,
        title: String,
        subtitle: String,
        categoryTitle: String? = nil,
        icon: KairoIcon,
        shortcutDisplay: String? = nil,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.categoryTitle = categoryTitle
        self.icon = icon
        self.shortcutDisplay = shortcutDisplay
        self.isEnabled = isEnabled
    }
}
