import CoreGraphics
import Foundation
import Observation

/// The tooltip currently owned by a hovered anchor view.
struct KairoTooltipPresentation: Identifiable {
    /// The anchor view that owns the bubble. Used as view identity so a new anchor
    /// gets its own transition rather than morphing the previous bubble.
    let id: UUID

    var text: String?
    var shortcut: String?

    /// Requested edge relative to the anchor. Flipped automatically if it would
    /// overflow the host window.
    let edge: KairoTooltipEdge

    /// Distance between the anchor edge and the bubble.
    let offset: CGFloat

    /// Anchor frame in window coordinates (bottom-left origin), kept in sync while
    /// the anchor moves.
    var anchor: CGRect

    /// Window that owns the anchor so each `KairoTooltipHostView` draws only its
    /// own window's tooltip.
    let windowNumber: Int
}

extension KairoTooltipPresentation {
    /// Converts the anchor from AppKit window coordinates (bottom-left origin) into
    /// the host view's local SwiftUI coordinates (top-left origin).
    func localAnchor(in hostFrame: CGRect) -> CGRect {
        CGRect(
            x: anchor.minX - hostFrame.minX,
            y: hostFrame.maxY - anchor.maxY,
            width: anchor.width,
            height: anchor.height
        )
    }
}

/// Arbitrates the single active floating tooltip bubble rendered by `KairoTooltipHostView`.
///
/// Hover tracking and the dwell timer live in `KairoTooltipModifier`; this presenter
/// keeps only the active presentation state and synchronizes anchor movement.
@MainActor
@Observable
final class KairoTooltipPresenter {
    static let shared = KairoTooltipPresenter()

    private(set) var presentation: KairoTooltipPresentation?

    /// Most recent presentation retained after dismissal so the host anchors the
    /// exit transition at the bubble's last position.
    private(set) var lastPresentation: KairoTooltipPresentation?

    init() {}

    /// Returns true when either `text` or `shortcut` contains visible characters.
    nonisolated static func hasContent(text: String?, shortcut: String?) -> Bool {
        let hasText = text.map {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        } ?? false
        let hasShortcut = shortcut.map {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        } ?? false

        return hasText || hasShortcut
    }

    func show(
        owner: UUID,
        text: String?,
        shortcut: String?,
        edge: KairoTooltipEdge,
        offset: CGFloat,
        anchor: CGRect,
        windowNumber: Int
    ) {
        let newPresentation = KairoTooltipPresentation(
            id: owner,
            text: text,
            shortcut: shortcut,
            edge: edge,
            offset: offset,
            anchor: anchor,
            windowNumber: windowNumber
        )

        presentation = newPresentation
        lastPresentation = newPresentation
    }

    func updateAnchor(owner: UUID, anchor: CGRect) {
        guard var current = presentation, current.id == owner else { return }

        current.anchor = anchor
        sync(current)
    }

    func updateContent(owner: UUID, text: String?, shortcut: String?) {
        guard var current = presentation, current.id == owner else { return }

        guard Self.hasContent(text: text, shortcut: shortcut) else {
            hide(owner: owner)
            return
        }

        current.text = text
        current.shortcut = shortcut
        sync(current)
    }

    func hide(owner: UUID) {
        guard presentation?.id == owner else { return }

        presentation = nil
    }

    /// Clears both the active tooltip and the cached exit-transition placement.
    func dismiss() {
        presentation = nil
        lastPresentation = nil
    }

    private func sync(_ presentation: KairoTooltipPresentation) {
        self.presentation = presentation

        if lastPresentation?.id == presentation.id {
            lastPresentation = presentation
        }
    }
}
