import SwiftUI

/// Accessible capsule page indicator strip for `TourSlideshowView`.
public struct TourPageIndicatorsView: View {
    public let pageCount: Int
    public let currentPageIndex: Int
    public let onSelectPage: (Int) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        pageCount: Int,
        currentPageIndex: Int,
        onSelectPage: @escaping (Int) -> Void
    ) {
        self.pageCount = pageCount
        self.currentPageIndex = currentPageIndex
        self.onSelectPage = onSelectPage
    }

    public var body: some View {
        HStack(spacing: SpacingTokens.sm - SpacingTokens.xxs) {
            ForEach(0..<pageCount, id: \.self) { index in
                let isSelected = index == currentPageIndex
                Button {
                    onSelectPage(index)
                } label: {
                    Capsule(style: .continuous)
                        .fill(
                            isSelected
                                ? ColorTokens.accentPrimary
                                : ColorTokens.contentDimmed.opacity(0.35)
                        )
                        .frame(
                            width: isSelected
                                ? LayoutTokens.Tour.indicatorActiveWidth
                                : LayoutTokens.Tour.indicatorInactiveWidth,
                            height: LayoutTokens.Tour.indicatorHeight
                        )
                        .padding(.vertical, SpacingTokens.xs)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .kairoCursor(.pointingHand)
                .accessibilityLabel("Slide \(index + 1) of \(pageCount)")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .animation(reduceMotion ? nil : AnimationTokens.interactiveSpring, value: currentPageIndex)
    }
}
