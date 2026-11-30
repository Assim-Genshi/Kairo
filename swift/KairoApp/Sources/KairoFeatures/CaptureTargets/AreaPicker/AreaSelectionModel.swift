import CoreGraphics
import Foundation
import Observation
import KairoDesignSystem

/// Pure drag-to-select, move, and corner-resize geometry state machine for the area picker.
@Observable
@MainActor
public final class AreaSelectionModel {
    public private(set) var activeDisplayID: UInt32?
    public private(set) var rect: CGRect?
    public private(set) var dragMode: AreaDragMode?
    public let recordAfterConfirm: Bool

    public init(
        initialSelection: AreaSelection? = nil,
        recordAfterConfirm: Bool = false,
        availableDisplays: [DisplayOption] = [],
        fallbackDisplayID: UInt32? = nil
    ) {
        self.recordAfterConfirm = recordAfterConfirm
        if let initialSelection {
            let resolved = Self.normalized(
                initialSelection,
                availableDisplays: availableDisplays,
                fallbackDisplayID: fallbackDisplayID
            )
            if resolved.rect.width >= LayoutTokens.Picker.minAreaExtent,
               resolved.rect.height >= LayoutTokens.Picker.minAreaExtent {
                self.activeDisplayID = resolved.displayID
                self.rect = resolved.rect
            }
        }
    }

    public var isDragging: Bool {
        dragMode != nil
    }

    public func rect(on displayID: UInt32) -> CGRect? {
        activeDisplayID == displayID ? rect : nil
    }

    /// Re-validates the active area selection when displays are connected, disconnected, or resized.
    public func reconcileDisplays(_ availableDisplays: [DisplayOption], fallbackDisplayID: UInt32?) {
        guard !isDragging, let current = confirmedSelection() else { return }
        let resolved = Self.normalized(
            current,
            availableDisplays: availableDisplays,
            fallbackDisplayID: fallbackDisplayID
        )
        activeDisplayID = resolved.displayID
        rect = resolved.rect
    }

    public func beginDrag(at point: CGPoint, onDisplay displayID: UInt32, in bounds: CGSize) {
        let clamped = Self.clamp(point, to: bounds)
        if activeDisplayID != displayID {
            activeDisplayID = displayID
            rect = nil
        }

        if let current = rect {
            if let hitCorner = Self.corner(near: clamped, in: current) {
                dragMode = .resize(oppositeAnchor: hitCorner.oppositePoint(in: current))
                return
            }
            if current.contains(clamped) {
                dragMode = .move(
                    offset: CGSize(width: clamped.x - current.minX, height: clamped.y - current.minY),
                    originalSize: current.size
                )
                return
            }
        }

        dragMode = .new(anchor: clamped)
        rect = CGRect(origin: clamped, size: .zero)
    }

    public func updateDrag(to point: CGPoint, onDisplay displayID: UInt32, in bounds: CGSize) {
        guard activeDisplayID == displayID, let dragMode else { return }
        let clamped = Self.clamp(point, to: bounds)

        switch dragMode {
        case .new(let anchor), .resize(let anchor):
            rect = Self.rect(from: anchor, to: clamped)
        case .move(let offset, let originalSize):
            let maxX = max(0, bounds.width - originalSize.width)
            let maxY = max(0, bounds.height - originalSize.height)
            let originX = min(max(0, clamped.x - offset.width), maxX)
            let originY = min(max(0, clamped.y - offset.height), maxY)
            rect = CGRect(origin: CGPoint(x: originX, y: originY), size: originalSize)
        }
    }

    public func endDrag() {
        dragMode = nil
        if let current = rect,
           current.width < LayoutTokens.Picker.minAreaExtent || current.height < LayoutTokens.Picker.minAreaExtent {
            rect = nil
        }
    }

    public func confirmedSelection() -> AreaSelection? {
        guard let activeDisplayID,
              let rect,
              rect.width >= LayoutTokens.Picker.minAreaExtent,
              rect.height >= LayoutTokens.Picker.minAreaExtent
        else {
            return nil
        }
        return AreaSelection(displayID: activeDisplayID, rect: rect.standardized)
    }

    /// Remaps a saved `AreaSelection` onto a connected display when its original display is
    /// unavailable and clamps its rectangle into that display's bounds so it always appears on screen.
    public static func normalized(
        _ selection: AreaSelection,
        availableDisplays: [DisplayOption],
        fallbackDisplayID: UInt32?
    ) -> AreaSelection {
        let standardized = selection.rect.standardized
        guard !availableDisplays.isEmpty else {
            return AreaSelection(displayID: selection.displayID, rect: standardized)
        }

        let targetDisplay = availableDisplays.first(where: { $0.id == selection.displayID })
            ?? fallbackDisplayID.flatMap { id in availableDisplays.first(where: { $0.id == id }) }
            ?? availableDisplays.first(where: \.isMain)
            ?? availableDisplays[0]

        let bounds = targetDisplay.boundsSize
        let minExtent = LayoutTokens.Picker.minAreaExtent
        guard bounds.width >= minExtent, bounds.height >= minExtent else {
            return AreaSelection(displayID: targetDisplay.id, rect: standardized)
        }

        let width = min(max(standardized.width, minExtent), bounds.width)
        let height = min(max(standardized.height, minExtent), bounds.height)
        let maxX = max(0, bounds.width - width)
        let maxY = max(0, bounds.height - height)
        let originX = min(max(0, standardized.origin.x), maxX)
        let originY = min(max(0, standardized.origin.y), maxY)

        return AreaSelection(
            displayID: targetDisplay.id,
            rect: CGRect(x: originX, y: originY, width: width, height: height)
        )
    }

    static func corner(near point: CGPoint, in rect: CGRect) -> AreaCorner? {
        let hitRadius = LayoutTokens.Picker.cornerHitRadius
        return AreaCorner.allCases.first { corner in
            let c = corner.point(in: rect)
            return hypot(c.x - point.x, c.y - point.y) <= hitRadius
        }
    }

    private static func clamp(_ point: CGPoint, to bounds: CGSize) -> CGPoint {
        CGPoint(
            x: min(max(0, point.x), max(0, bounds.width)),
            y: min(max(0, point.y), max(0, bounds.height))
        )
    }

    private static func rect(from a: CGPoint, to b: CGPoint) -> CGRect {
        CGRect(
            x: min(a.x, b.x),
            y: min(a.y, b.y),
            width: abs(b.x - a.x),
            height: abs(b.y - a.y)
        )
    }
}
