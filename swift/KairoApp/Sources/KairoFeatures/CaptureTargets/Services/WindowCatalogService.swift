import Foundation
import KairoKit

/// Queries recordable on-screen windows via `KairoClient` off the main actor.
public struct WindowCatalogService: WindowCataloging {
    public init() {}

    public func fetchPickableWindows() async -> [PickableWindow] {
        await Task.detached(priority: .userInitiated) {
            KairoClient.pickableWindows().map(PickableWindow.init(dto:))
        }.value
    }
}
