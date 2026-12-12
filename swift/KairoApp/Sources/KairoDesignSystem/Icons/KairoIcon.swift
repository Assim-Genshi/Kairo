import Foundation

/// Type-safe catalog of Kubai Line icons baked locally into `KairoDesignSystem/Resources/Icons`.
///
/// To add a new Kubai Line icon:
/// 1. Add a case below whose raw value matches the upstream Kubai Line icon name
///    (e.g. `case wandSparkles = "wand-sparkles"`).
/// 2. Run `./scripts/sync-icons.sh` to bake crisp template PNGs for all 4 variants.
public enum KairoIcon: String, CaseIterable, Hashable, Sendable {
    case appWindowMac = "app-window-mac"
    case appearance
    case arrowLeftRight = "arrow-left-right"
    case arrowUpDown = "arrow-up-down"
    case ban
    case bookmark
    case camera
    case cameraOff = "camera-off"
    case chartBellCurve = "chart-bell-curve"
    case check
    case chevronDown = "chevron-down"
    case chevronLeft = "chevron-left"
    case chevronRight = "chevron-right"
    case circle
    case circleDot = "circle-dot"
    case closedCaption = "closed-caption"
    case copy
    case crop
    case crosshair
    case cursor
    case download
    case externalLink = "external-link"
    case eyeOff = "eye-off"
    case film
    case flower
    case folderOpen = "folder-open"
    case fullscreen
    case heart
    case image
    case info
    case keyboard
    case laptop
    case layoutPanelLeft = "layout-panel-left"
    case mic
    case micOff = "mic-off"
    case monitor
    case moonStar = "moon-star"
    case mousePointerClick = "mouse-pointer-click"
    case music
    case panelBottomClose = "panel-bottom-close"
    case panelBottomOpen = "panel-bottom-open"
    case pause
    case play
    case plus
    case pointer
    case power
    case record
    case redo2 = "redo-2"
    case `repeat` = "repeat"
    case save
    case scissors
    case search
    case settings
    case sliders
    case smartphone
    case sparkles
    case stop
    case sunDim = "sun-dim"
    case tablet
    case target
    case trash
    case triangleAlert = "triangle-alert"
    case undo2 = "undo-2"
    case video
    case volume
    case volume2 = "volume-2"
    case volumeX = "volume-x"
    case wandSparkles = "wand-sparkles"
    case x
    case zoomIn = "zoom-in"
    case zoomOut = "zoom-out"
}
