import SwiftUI
import KairoDesignSystem

/// Visual configuration shared by every timeline track row and its interactive blocks.
public struct TimelineTrackStyle: Sendable {
    public let title: String
    public let icon: KairoIcon
    public let accentColor: Color
    public let rowHeight: CGFloat

    public init(title: String, icon: KairoIcon, accentColor: Color, rowHeight: CGFloat) {
        self.title = title
        self.icon = icon
        self.accentColor = accentColor
        self.rowHeight = rowHeight
    }

    public static let clips = TimelineTrackStyle(
        title: "Video",
        icon: .film,
        accentColor: ColorTokens.trackClip,
        rowHeight: LayoutTokens.Editor.timelineTrackHeight
    )

    public static let zoom = TimelineTrackStyle(
        title: "Zoom",
        icon: .zoomIn,
        accentColor: ColorTokens.trackZoom,
        rowHeight: LayoutTokens.Editor.timelineCompactTrackHeight
    )

    public static let mask = TimelineTrackStyle(
        title: "Masks",
        icon: .eyeOff,
        accentColor: ColorTokens.trackMask,
        rowHeight: LayoutTokens.Editor.timelineCompactTrackHeight
    )

    public static let voiceOver = TimelineTrackStyle(
        title: "Voice-Over",
        icon: .mic,
        accentColor: ColorTokens.trackVoiceOver,
        rowHeight: LayoutTokens.Editor.timelineCompactTrackHeight
    )

    public static let layout = TimelineTrackStyle(
        title: "Camera",
        icon: .layoutPanelLeft,
        accentColor: ColorTokens.trackLayout,
        rowHeight: LayoutTokens.Editor.timelineCompactTrackHeight
    )
}
