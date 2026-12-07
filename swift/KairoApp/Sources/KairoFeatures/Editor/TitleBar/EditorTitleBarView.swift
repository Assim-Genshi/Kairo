import SwiftUI
import KairoDesignSystem
import KairoKit

/// Custom transparent Editor window title bar:
/// - Left: traffic-light clearance (managed by `Lights`) + brand mark + Library button
/// - Center: `EditorProjectSwitcherView` menu pill showing the active project & recent projects
/// - Right: secondary `KairoButton`-styled Presets menu + primary Export button
public struct EditorTitleBarView: View {
    private let model: EditorModel
    private let isFullScreen: Bool
    private let recentProjectsLoader: @Sendable (Int) -> [ProjectSummaryDto]
    private let onSelectProject: (String) -> Void
    private let onOpenLibrary: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        model: EditorModel,
        isFullScreen: Bool = false,
        recentProjectsLoader: @escaping @Sendable (Int) -> [ProjectSummaryDto] = EditorProjectSwitcherView.defaultRecentProjectsLoader,
        onSelectProject: @escaping (String) -> Void,
        onOpenLibrary: @escaping () -> Void
    ) {
        self.model = model
        self.isFullScreen = isFullScreen
        self.recentProjectsLoader = recentProjectsLoader
        self.onSelectProject = onSelectProject
        self.onOpenLibrary = onOpenLibrary
    }

    private var trafficLightClearance: CGFloat {
        LayoutTokens.TrafficLights.clearance(isFullScreen: isFullScreen)
    }

    public var body: some View {
        let openLibraryCommand = KairoCommandCatalog.command(for: .windowOpenLibrary)
        let commandBarCommand = KairoCommandCatalog.command(for: .editorCommandBar)
        let exportCommand = KairoCommandCatalog.command(for: .editorExport)

        HStack(spacing: SpacingTokens.sm) {
            // Left: Traffic light clearance + brand mark + Library button
            HStack(spacing: SpacingTokens.sm) {
                if trafficLightClearance > 0 {
                    Color.clear
                        .frame(width: trafficLightClearance, height: 1)
                        .allowsHitTesting(false)
                }

                HStack(spacing: SpacingTokens.xs) {
                    KairoLogoView(size: LayoutTokens.Controls.compactIconSize)
                        .foregroundStyle(ColorTokens.accentPrimary)

                    Text("kairo")
                        .font(TypographyTokens.windowTitle)
                        .foregroundStyle(ColorTokens.contentPrimary)
                }
                .padding(.trailing, SpacingTokens.xs)
                .allowsHitTesting(false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Kairo")

                KairoButton(
                    iconOnlyCommand: openLibraryCommand,
                    variant: .secondary,
                    size: .compact
                ) {
                    onOpenLibrary()
                }
            }

            Spacer(minLength: SpacingTokens.md)

            // Right: Command Bar + Presets + Export
            HStack(spacing: SpacingTokens.xs) {
                KairoButton(
                    iconOnlyCommand: commandBarCommand,
                    variant: .secondary,
                    size: .compact
                ) {
                    KairoCommandDispatcher.shared.dispatch(commandBarCommand.id, editorModel: model)
                }

                EditorPresetsMenuView(model: model)

                KairoButton(
                    command: exportCommand,
                    titleOverride: model.exportState.isExporting
                        ? String(format: "%.0f%%", model.exportState.progress * 100)
                        : nil,
                    variant: .primary,
                    size: .compact
                ) {
                    KairoCommandDispatcher.shared.dispatch(exportCommand.id, editorModel: model)
                }
            }
        }
        .padding(.horizontal, LayoutTokens.FloatingPanel.outerPadding)
        .frame(maxWidth: .infinity)
        .frame(height: LayoutTokens.Editor.titleBarHeight)
        .overlay(alignment: .center) {
            EditorProjectSwitcherView(
                model: model,
                recentProjectsLoader: recentProjectsLoader,
                onSelectProject: onSelectProject,
                onOpenLibrary: onOpenLibrary
            )
        }
        .animation(reduceMotion ? nil : AnimationTokens.interactiveSpring, value: isFullScreen)
    }
}
