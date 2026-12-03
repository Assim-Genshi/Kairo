import Foundation
import KeyboardShortcuts

/// Resolved visual metadata for a command in its active or inactive state.
public struct KairoCommandPresentation: Hashable, Sendable {
    public let title: String
    public let subtitle: String
    public let icon: KairoIcon
    public let shortcutDisplay: String?
    public let tooltipText: String

    public init(
        title: String,
        subtitle: String,
        icon: KairoIcon,
        shortcutDisplay: String?,
        tooltipText: String
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.shortcutDisplay = shortcutDisplay
        self.tooltipText = tooltipText
    }
}

/// Domain-agnostic command presentation protocol consumed by `KairoDesignSystem`
/// buttons, tooltips, and future Command Bar UI without depending on `KairoFeatures`.
public protocol KairoCommandDescriptor: Sendable {
    var commandIdentifier: String { get }
    var title: String { get }
    var alternateTitle: String? { get }
    var subtitle: String { get }
    var alternateSubtitle: String? { get }
    var icon: KairoIcon { get }
    var alternateIcon: KairoIcon? { get }
    var shortcutName: KeyboardShortcuts.Name? { get }
}

extension KairoCommandDescriptor {
    public var alternateTitle: String? { nil }
    public var alternateSubtitle: String? { nil }
    public var alternateIcon: KairoIcon? { nil }

    /// Resolves the command's title for the given active/toggled state.
    public func resolvedTitle(isActive: Bool = false) -> String {
        if isActive, let alternateTitle {
            return alternateTitle
        }
        return title
    }

    /// Resolves the command's subtitle for the given active/toggled state.
    public func resolvedSubtitle(isActive: Bool = false) -> String {
        if isActive, let alternateSubtitle {
            return alternateSubtitle
        }
        return subtitle
    }

    /// Resolves the command's Kubai icon for the given active/toggled state.
    public func resolvedIcon(isActive: Bool = false) -> KairoIcon {
        if isActive, let alternateIcon {
            return alternateIcon
        }
        return icon
    }

    /// Live shortcut assigned to this command (default or user-customized).
    @MainActor
    public var currentShortcut: KeyboardShortcuts.Shortcut? {
        shortcutName?.shortcut
    }

    /// Formatted shortcut text for tooltips and Command Bar rows (for example `"⌘Z"`).
    @MainActor
    public var shortcutDisplay: String? {
        currentShortcut?.displayString
    }

    /// Full tooltip string combining the command description and shortcut badge if assigned.
    @MainActor
    public func tooltipText(isActive: Bool = false) -> String {
        let base = resolvedSubtitle(isActive: isActive)
        let label = base.isEmpty ? resolvedTitle(isActive: isActive) : base
        if let shortcutDisplay, !shortcutDisplay.isEmpty {
            return "\(label) (\(shortcutDisplay))"
        }
        return label
    }

    /// Snapshot of all visual presentation fields for UI components.
    @MainActor
    public func presentation(isActive: Bool = false) -> KairoCommandPresentation {
        KairoCommandPresentation(
            title: resolvedTitle(isActive: isActive),
            subtitle: resolvedSubtitle(isActive: isActive),
            icon: resolvedIcon(isActive: isActive),
            shortcutDisplay: shortcutDisplay,
            tooltipText: tooltipText(isActive: isActive)
        )
    }
}
