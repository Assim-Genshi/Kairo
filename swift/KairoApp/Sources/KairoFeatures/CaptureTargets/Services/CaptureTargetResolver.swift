import Foundation
import KairoKit

/// Pure mapper converting Swift `CaptureTarget` values into FFI `RecordTargetDto` payloads.
public enum CaptureTargetResolver {
    public static func resolve(_ target: CaptureTarget) -> RecordTargetDto {
        switch target {
        case .display(let id):
            .display(id: id)
        case .window(let window):
            .window(id: window.id)
        case .area(let area):
            .area(
                displayId: area.displayID,
                x: area.rect.origin.x,
                y: area.rect.origin.y,
                width: area.rect.size.width,
                height: area.rect.size.height
            )
        }
    }
}
