import Foundation

/// Sort order for recordings shown in the Kairo Project Library.
public enum ProjectLibrarySortOrder: String, CaseIterable, Hashable, Sendable {
    case newest
    case oldest
    case name
    case longest

    public var label: String {
        switch self {
        case .newest: return "Newest"
        case .oldest: return "Oldest"
        case .name: return "Name"
        case .longest: return "Longest"
        }
    }
}
