import SwiftUI

/// Recessed recording timer pill sharing the exact outer height, surface, and continuous corner
/// radius of `KairoSegmentedTabs`. Displays an accent recording dot that only blinks while active,
/// and morphs smoothly into a soft paused state (`||` indicator, secondary tint, and subtle tactile
/// pulse) when `isPaused` is `true`.
public struct KairoRecordingTimer: View {
    private let text: String
    private let isBlinking: Bool
    private let isPaused: Bool
    private let size: KairoButtonSize
    private let accessibilityLabelText: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDotDimmed = false
    @State private var isFeedbackPulsing = false
    @State private var pauseFeedbackGeneration = 0

    public init(
        _ text: String,
        isBlinking: Bool = false,
        isPaused: Bool = false,
        size: KairoButtonSize = .regular,
        accessibilityLabel: String? = nil
    ) {
        self.text = text
        self.isBlinking = isBlinking
        self.isPaused = isPaused
        self.size = size
        self.accessibilityLabelText = accessibilityLabel
    }

    private var shouldPulse: Bool {
        isBlinking && !isPaused && !reduceMotion
    }

    public var body: some View {
        HStack(spacing: LayoutTokens.RecordingTimer.dotGap) {
            ZStack {
                Circle()
                    .fill(ColorTokens.accentPrimary)
                    .frame(
                        width: LayoutTokens.RecordingTimer.dotSize,
                        height: LayoutTokens.RecordingTimer.dotSize
                    )
                    .opacity(isPaused ? 0.0 : (isDotDimmed ? OpacityTokens.recordingDotDimmed : 1.0))
                    .scaleEffect(isPaused ? 0.55 : 1.0)

                HStack(spacing: LayoutTokens.RecordingTimer.pauseBarGap) {
                    Capsule(style: .continuous)
                        .fill(ColorTokens.contentSecondary)
                        .frame(
                            width: LayoutTokens.RecordingTimer.pauseBarWidth,
                            height: LayoutTokens.RecordingTimer.dotSize
                        )

                    Capsule(style: .continuous)
                        .fill(ColorTokens.contentSecondary)
                        .frame(
                            width: LayoutTokens.RecordingTimer.pauseBarWidth,
                            height: LayoutTokens.RecordingTimer.dotSize
                        )
                }
                .opacity(isPaused ? 1.0 : 0.0)
                .scaleEffect(isPaused ? 1.0 : 0.55)
            }
            .frame(
                width: LayoutTokens.RecordingTimer.dotSize,
                height: LayoutTokens.RecordingTimer.dotSize
            )
            .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isPaused)

            ZStack {
                Text(text)
                    .font(TypographyTokens.timer)
                    .foregroundStyle(ColorTokens.accentPrimary)
                    .lineLimit(1)
                    .contentTransition(.numericText())
                    .opacity(isPaused ? 0.0 : 1.0)

                Text(text)
                    .font(TypographyTokens.timer)
                    .foregroundStyle(ColorTokens.contentSecondary)
                    .lineLimit(1)
                    .contentTransition(.numericText())
                    .opacity(isPaused ? 1.0 : 0.0)
            }
            .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: text)
            .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isPaused)
        }
        .padding(.horizontal, LayoutTokens.RecordingTimer.horizontalPadding)
        .frame(height: size.height)
        .background(ColorTokens.secondary)
        .clipShape(.rect(cornerRadius: LayoutTokens.RecordingTimer.containerRadius, style: .continuous))
        .scaleEffect(isFeedbackPulsing ? AnimationTokens.pressScale : 1.0)
        .onChange(of: isPaused) { _, _ in
            guard !reduceMotion else { return }
            pauseFeedbackGeneration &+= 1
        }
        .task(id: pauseFeedbackGeneration) {
            guard pauseFeedbackGeneration > 0, !reduceMotion else { return }
            withAnimation(AnimationTokens.fastAnimation) {
                isFeedbackPulsing = true
            }
            do {
                try await Task.sleep(for: .seconds(AnimationTokens.fast))
            } catch {
                isFeedbackPulsing = false
                return
            }
            withAnimation(AnimationTokens.interactiveSpring) {
                isFeedbackPulsing = false
            }
        }
        .task(id: shouldPulse) {
            guard shouldPulse else {
                withAnimation(reduceMotion ? nil : AnimationTokens.fastAnimation) {
                    isDotDimmed = false
                }
                return
            }

            while !Task.isCancelled {
                withAnimation(AnimationTokens.recordingDotBlink) {
                    isDotDimmed.toggle()
                }
                do {
                    try await Task.sleep(for: .seconds(AnimationTokens.recordingDotBlinkDuration))
                } catch {
                    break
                }
            }
            isDotDimmed = false
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            accessibilityLabelText
                ?? (isPaused ? "Recording paused at \(text)" : "Recording elapsed \(text)")
        )
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoRecordingTimer") {
    HStack(spacing: SpacingTokens.Stack.regular) {
        KairoRecordingTimer("00:00", isBlinking: false)
        KairoRecordingTimer("03:15", isBlinking: true)
        KairoRecordingTimer("03:15", isBlinking: false, isPaused: true)
    }
    .padding(SpacingTokens.xl)
    .background(ColorTokens.primary)
}
#endif
