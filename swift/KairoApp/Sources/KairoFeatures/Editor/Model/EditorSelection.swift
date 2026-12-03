import Foundation
import KairoKit

/// Active timeline/canvas selection driving the contextual left sidebar inspector.
public enum EditorSelection: Equatable, Hashable, Sendable {
    case none
    case slice(UInt64)
    case cutSeam(incomingSliceID: UInt64)
    case zoom(UInt64)
    case mask(UInt64)
    case layout(UInt64)
    case voiceOver(UInt64)

    public var isNone: Bool {
        if case .none = self { return true }
        return false
    }

    public var title: String {
        switch self {
        case .none: return ""
        case .slice: return "Clip"
        case .cutSeam: return "Cut Transition"
        case .zoom: return "Zoom"
        case .mask: return "Mask"
        case .layout: return "Camera Layout"
        case .voiceOver: return "Voice-Over"
        }
    }

    public var ffiSelection: SelectionDto {
        switch self {
        case .none, .cutSeam, .voiceOver:
            return .none
        case .slice(let id):
            return .slice(id: id)
        case .zoom(let id):
            return .zoom(id: id)
        case .mask(let id):
            return .mask(id: id)
        case .layout(let id):
            return .layout(id: id)
        }
    }
}
