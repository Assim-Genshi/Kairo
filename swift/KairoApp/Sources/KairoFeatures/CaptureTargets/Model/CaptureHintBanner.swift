import KairoDesignSystem

/// Non-blocking banner shown above the recording toolbar when permissions or capture state need attention.
public struct CaptureHintBanner: Equatable, Sendable {
    public let message: String
    public let icon: KairoIcon?
    public let tone: KairoHintPillTone
    public let action: CaptureHintActionKind?

    public init(
        message: String,
        icon: KairoIcon? = nil,
        tone: KairoHintPillTone = .neutral,
        action: CaptureHintActionKind? = nil
    ) {
        self.message = message
        self.icon = icon
        self.tone = tone
        self.action = action
    }
}
