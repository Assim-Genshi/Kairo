import Foundation
import KairoDesignSystem
import KeyboardShortcuts

/// Single-source-of-truth command model combining metadata, Kubai icon, `KeyboardShortcuts` binding,
/// Command Bar search metadata, and pure typed `KairoCommandAction` intent.
public struct KairoCommand: Identifiable, Hashable, Sendable, KairoCommandDescriptor {
    public let id: KairoCommandID
    public let title: String
    public let alternateTitle: String?
    public let menuTitle: String?
    public let subtitle: String
    public let alternateSubtitle: String?
    public let icon: KairoIcon
    public let alternateIcon: KairoIcon?
    public let shortcutName: KeyboardShortcuts.Name?
    public let category: KairoCommandCategory
    public let scope: KairoCommandScope
    public let keywords: [String]
    public let action: KairoCommandAction

    public var commandIdentifier: String { id.rawValue }

    /// Label shown in macOS `NSMenu` / `CommandGroup` items (falls back to `title`).
    public func resolvedMenuTitle(isActive: Bool = false) -> String {
        if isActive, let alternateTitle {
            return alternateTitle
        }
        return menuTitle ?? title
    }

    public init(
        id: KairoCommandID,
        title: String,
        alternateTitle: String? = nil,
        menuTitle: String? = nil,
        subtitle: String,
        alternateSubtitle: String? = nil,
        icon: KairoIcon,
        alternateIcon: KairoIcon? = nil,
        shortcutName: KeyboardShortcuts.Name? = nil,
        category: KairoCommandCategory,
        scope: KairoCommandScope,
        keywords: [String] = [],
        action: KairoCommandAction
    ) {
        self.id = id
        self.title = title
        self.alternateTitle = alternateTitle
        self.menuTitle = menuTitle
        self.subtitle = subtitle
        self.alternateSubtitle = alternateSubtitle
        self.icon = icon
        self.alternateIcon = alternateIcon
        self.shortcutName = shortcutName
        self.category = category
        self.scope = scope
        self.keywords = keywords
        self.action = action
    }
}
