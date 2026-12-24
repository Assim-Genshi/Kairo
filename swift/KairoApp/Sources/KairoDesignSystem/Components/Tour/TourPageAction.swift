import Foundation

/// Interactive secondary or external-link action rendered inside a `TourPage` via `KairoButton`.
public struct TourPageAction: Identifiable {
    public let id: String
    public let title: String
    public let icon: KairoIcon?
    public let variant: KairoButtonVariant
    public let isDisabled: Bool
    public let url: URL?
    public let handler: (@MainActor () -> Void)?

    public init(
        id: String,
        title: String,
        icon: KairoIcon? = nil,
        variant: KairoButtonVariant = .secondary,
        isDisabled: Bool = false,
        url: URL? = nil,
        handler: (@MainActor () -> Void)? = nil
    ) {
        self.id = id
        self.title = title
        self.icon = icon
        self.variant = variant
        self.isDisabled = isDisabled
        self.url = url
        self.handler = handler
    }
}
