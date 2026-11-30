import SwiftUI

/// Visual emphasis tone for `KairoHintPill`.
public enum KairoHintPillTone: Hashable, Sendable {
    case neutral
    case accent

    public var iconColor: Color {
        switch self {
        case .neutral: ColorTokens.contentSecondary
        case .accent: ColorTokens.accentPrimary
        }
    }

    public var borderBottomColor: Color {
        switch self {
        case .neutral: ColorTokens.borderPrimary
        case .accent: ColorTokens.borderAccent
        }
    }
}
