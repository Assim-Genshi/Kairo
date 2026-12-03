import Foundation

/// Context where a command and its local keyboard shortcut are active.
public enum KairoCommandScope: String, CaseIterable, Hashable, Codable, Sendable {
    case global
    case editor
    case library
}
