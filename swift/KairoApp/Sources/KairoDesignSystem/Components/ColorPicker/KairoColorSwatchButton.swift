import SwiftUI

/// Compact labeled color picker swatch styled with Kairo's continuous corners and hairline border.
public struct KairoColorSwatchButton: View {
    private let title: String
    @Binding private var color: Color
    private let hexLabel: String?
    private let supportsOpacity: Bool

    public init(
        _ title: String,
        selection: Binding<Color>,
        hexLabel: String? = nil,
        supportsOpacity: Bool = false
    ) {
        self.title = title
        self._color = selection
        self.hexLabel = hexLabel
        self.supportsOpacity = supportsOpacity
    }

    public var body: some View {
        HStack(spacing: SpacingTokens.sm) {
            Text(title)
                .font(TypographyTokens.inspectorLabel)
                .foregroundStyle(ColorTokens.contentPrimary)
                .lineLimit(1)

            Spacer(minLength: SpacingTokens.xs)

            if let hexLabel {
                Text(hexLabel.uppercased())
                    .font(TypographyTokens.monoSmall)
                    .foregroundStyle(ColorTokens.contentDimmed)
            }

            ColorPicker("", selection: $color, supportsOpacity: supportsOpacity)
                .labelsHidden()
                .frame(width: LayoutTokens.Editor.colorSwatchSize, height: LayoutTokens.Editor.colorSwatchSize)
        }
    }
}
