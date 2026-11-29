import Foundation

/// Describes one tab option inside `KairoSegmentedTabs`.
public struct KairoSegmentOption<Value: Hashable & Sendable>: Identifiable, Hashable, Sendable {
    public let value: Value
    public let title: String?
    public let icon: KairoIcon?
    public let accessibilityLabel: String

    public var id: Value { value }

    public init(
        value: Value,
        title: String,
        icon: KairoIcon? = nil
    ) {
        self.value = value
        self.title = title
        self.icon = icon
        self.accessibilityLabel = title
    }

    public init(
        value: Value,
        icon: KairoIcon,
        accessibilityLabel: String
    ) {
        self.value = value
        self.title = nil
        self.icon = icon
        self.accessibilityLabel = accessibilityLabel
    }
}
