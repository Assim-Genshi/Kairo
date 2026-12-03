import SwiftUI

/// Tracks hover and the dwell delay on an anchor view, handing presentation to
/// `KairoTooltipHostView` so the bubble is never clipped by ancestor containers.
struct KairoTooltipModifier: ViewModifier {
    let text: String?
    let shortcut: String?
    let edge: KairoTooltipEdge
    let offset: CGFloat

    @State private var isHovered = false
    @State private var showTask: Task<Void, Never>?
    @State private var anchorFrame: CGRect = .zero
    @State private var anchorWindowNumber: Int = 0
    @State private var ownerID = UUID()

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var hasContent: Bool {
        KairoTooltipPresenter.hasContent(text: text, shortcut: shortcut)
    }

    private var isAnchorReady: Bool {
        anchorFrame.width > 0 && anchorFrame.height > 0
    }

    private var presentationAnimation: Animation {
        guard !reduceMotion else {
            return .easeInOut(duration: AnimationTokens.tooltipFadeDuration)
        }

        return .spring(
            duration: AnimationTokens.tooltipFadeDuration,
            bounce: AnimationTokens.tooltipPresentationBounce
        )
    }

    private var dismissalAnimation: Animation {
        .easeInOut(duration: AnimationTokens.tooltipFadeDuration)
    }

    func body(content: Content) -> some View {
        if hasContent {
            content
                .overlay {
                    KairoHoverTracking { hovering, anchor, windowNumber in
                        handleHover(
                            hovering,
                            anchor: anchor,
                            windowNumber: windowNumber
                        )
                    }
                }
                .onChange(of: text) { _, newValue in
                    KairoTooltipPresenter.shared.updateContent(
                        owner: ownerID,
                        text: newValue,
                        shortcut: shortcut
                    )
                }
                .onChange(of: shortcut) { _, newValue in
                    KairoTooltipPresenter.shared.updateContent(
                        owner: ownerID,
                        text: text,
                        shortcut: newValue
                    )
                }
                .onDisappear {
                    cancelShowTask()
                    isHovered = false
                    KairoTooltipPresenter.shared.hide(owner: ownerID)
                }
        } else {
            content
        }
    }
}

private extension KairoTooltipModifier {
    func handleHover(_ hovering: Bool, anchor: CGRect, windowNumber: Int) {
        if anchor != .zero {
            anchorFrame = anchor
            anchorWindowNumber = windowNumber
            KairoTooltipPresenter.shared.updateAnchor(owner: ownerID, anchor: anchor)
        }

        guard hovering != isHovered else { return }

        isHovered = hovering
        cancelShowTask()

        guard hovering else {
            withAnimation(dismissalAnimation) {
                KairoTooltipPresenter.shared.hide(owner: ownerID)
            }
            return
        }

        showTask = Task { @MainActor in
            do {
                try await Task.sleep(for: .seconds(AnimationTokens.tooltipDelay))
            } catch {
                return
            }
            guard !Task.isCancelled, isHovered, isAnchorReady else { return }

            withAnimation(presentationAnimation) {
                KairoTooltipPresenter.shared.show(
                    owner: ownerID,
                    text: text,
                    shortcut: shortcut,
                    edge: edge,
                    offset: offset,
                    anchor: anchorFrame,
                    windowNumber: anchorWindowNumber
                )
            }
        }
    }

    func cancelShowTask() {
        showTask?.cancel()
        showTask = nil
    }
}
