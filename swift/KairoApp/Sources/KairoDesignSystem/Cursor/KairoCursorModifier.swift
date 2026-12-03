import AppKit
import SwiftUI

private struct KairoCursorViewModifier: ViewModifier {
    let cursor: KairoCursor
    @State private var isPushed = false

    func body(content: Content) -> some View {
        content
            .onHover { hovering in
                if hovering {
                    if !isPushed {
                        cursor.nsCursor.push()
                        isPushed = true
                    }
                } else if isPushed {
                    NSCursor.pop()
                    isPushed = false
                }
            }
            .onDisappear {
                if isPushed {
                    NSCursor.pop()
                    isPushed = false
                }
            }
    }
}

public extension View {
    /// Applies a `KairoCursor` while the pointer hovers over this view, balancing push/pop safely.
    func kairoCursor(_ cursor: KairoCursor) -> some View {
        modifier(KairoCursorViewModifier(cursor: cursor))
    }
}
