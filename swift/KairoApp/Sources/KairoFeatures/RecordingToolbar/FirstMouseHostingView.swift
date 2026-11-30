import AppKit
import SwiftUI

/// `NSHostingView` that delivers the very first click to SwiftUI controls even when the
/// hosting window is not key, so toolbar controls respond on a single click.
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
