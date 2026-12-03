import SwiftUI
import KairoDesignSystem
import KairoKit

/// Clickable strip warning the user when private content under a mask is exposed outside its time range.
public struct TimelineExposureStripView: View {
    private let model: EditorModel
    private let space: TimelineCoordinateSpace

    public init(model: EditorModel, space: TimelineCoordinateSpace) {
        self.model = model
        self.space = space
    }

    public var body: some View {
        ZStack(alignment: .leading) {
            ColorTokens.trackWarning.opacity(0.08)

            ForEach(Array(model.exposures.enumerated()), id: \.offset) { _, exposure in
                let xStart = space.x(forPlaybackMs: exposure.startPlaybackMs)
                let xEnd = space.x(forPlaybackMs: exposure.endPlaybackMs)
                let width = max(22, xEnd - xStart)

                Button {
                    model.seek(toPlaybackMs: exposure.startPlaybackMs)
                    model.cutExposure(exposure)
                } label: {
                    HStack(spacing: SpacingTokens.xxs) {
                        KairoIconView(.triangleAlert, size: 11)
                        if width >= 54 {
                            Text("Cut exposed")
                                .font(TypographyTokens.monoSmall)
                                .lineLimit(1)
                        }
                    }
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, SpacingTokens.xs)
                    .frame(width: width, height: 18)
                    .background(ColorTokens.trackWarning)
                    .clipShape(.rect(cornerRadius: RadiusTokens.xs * 0.75, style: .continuous))
                }
                .buttonStyle(.plain)
                .kairoCursor(.pointingHand)
                .kairoTooltip("Masked content may be visible here — click to cut this span", edge: .top)
                .offset(x: xStart)
            }
        }
        .frame(width: space.contentWidth, height: 24)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(height: BorderTokens.hairlineBorder)
        }
    }
}
