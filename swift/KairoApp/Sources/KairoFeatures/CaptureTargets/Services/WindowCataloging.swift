import Foundation

/// Abstraction over Rust's window-catalog query so picker models/coordinators can be unit-tested.
public protocol WindowCataloging: Sendable {
    func fetchPickableWindows() async -> [PickableWindow]
}
