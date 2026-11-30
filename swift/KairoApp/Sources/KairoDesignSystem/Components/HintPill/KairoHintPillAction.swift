import Foundation

/// Optional trailing action button displayed inside `KairoHintPill`.
public struct KairoHintPillAction {
    public let title: String
    public let variant: KairoButtonVariant
    public let handler: () -> Void

    public init(
        title: String,
        variant: KairoButtonVariant = .primary,
        handler: @escaping () -> Void
    ) {
        self.title = title
        self.variant = variant
        self.handler = handler
    }
}
