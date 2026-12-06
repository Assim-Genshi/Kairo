import SwiftUI
import KairoDesignSystem
import KairoKit

/// Standalone Project Library view allowing users to browse, search, open, rename, or delete `.kairo` projects.
public struct ProjectLibraryView: View {
    @Bindable private var model: ProjectLibraryModel
    private let isFullScreen: Bool
    private let onOpenProject: (String) -> Void
    private let onOpenFromDisk: () -> Void
    private let onStartNewRecording: () -> Void

    public init(
        model: ProjectLibraryModel,
        isFullScreen: Bool = false,
        onOpenProject: @escaping (String) -> Void,
        onOpenFromDisk: @escaping () -> Void,
        onStartNewRecording: @escaping () -> Void
    ) {
        self.model = model
        self.isFullScreen = isFullScreen
        self.onOpenProject = onOpenProject
        self.onOpenFromDisk = onOpenFromDisk
        self.onStartNewRecording = onStartNewRecording
    }

    private let columns = [
        GridItem(
            .adaptive(minimum: LayoutTokens.Editor.libraryCardMinWidth),
            spacing: SpacingTokens.md,
            alignment: .top
        )
    ]

    public var body: some View {
        VStack(spacing: 0) {
            ProjectLibraryTitleBarView(
                model: model,
                isFullScreen: isFullScreen,
                onOpenFromDisk: onOpenFromDisk,
                onStartNewRecording: onStartNewRecording
            )

            if let errorMessage = model.errorMessage {
                KairoHintPill(errorMessage, icon: .triangleAlert, tone: .accent)
                    .padding(.top, SpacingTokens.xs)
                    .padding(.horizontal, LayoutTokens.FloatingPanel.outerPadding)
            }

            contentArea
        }
        .frame(
            minWidth: LayoutTokens.Editor.libraryMinWidth,
            minHeight: LayoutTokens.Editor.libraryMinHeight
        )
        .background {
            KairoCanvasBackground()
        }
        .onAppear {
            model.refresh()
        }
        .overlay {
            KairoTooltipHostView()
        }
    }

    @ViewBuilder
    private var contentArea: some View {
        let items = model.filteredProjects
        if items.isEmpty {
            VStack(spacing: SpacingTokens.md) {
                KairoIconView(.film, size: LayoutTokens.Controls.regularIconSize + SpacingTokens.sm)
                    .foregroundStyle(ColorTokens.contentDimmed)

                Text(model.searchQuery.isEmpty ? "No Recordings Yet" : "No Matching Recordings")
                    .font(TypographyTokens.windowTitle)
                    .foregroundStyle(ColorTokens.contentPrimary)

                Text(
                    model.searchQuery.isEmpty
                        ? "Start a new screen recording or open any .kairo package from disk."
                        : "Try a different search term or open a recording from Finder."
                )
                .font(TypographyTokens.inspectorLabel)
                .foregroundStyle(ColorTokens.contentSecondary)
                .multilineTextAlignment(.center)

                HStack(spacing: SpacingTokens.sm) {
                    let openCommand = KairoCommandCatalog.command(for: .windowOpenRecording)
                    let newRecordingCommand = KairoCommandCatalog.command(for: .libraryNewRecording)

                    KairoButton(
                        command: openCommand,
                        titleOverride: openCommand.resolvedMenuTitle(),
                        variant: .secondary,
                        size: .compact
                    ) {
                        onOpenFromDisk()
                    }
                    KairoButton(command: newRecordingCommand, variant: .primary, size: .compact) {
                        onStartNewRecording()
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(SpacingTokens.xl)
        } else {
            ScrollView {
                LazyVGrid(columns: columns, spacing: SpacingTokens.md) {
                    ForEach(items, id: \.path) { item in
                        ProjectLibraryCardView(
                            project: item,
                            thumbnail: model.thumbnails[item.path],
                            onOpen: { onOpenProject(item.path) },
                            onRename: { newName in model.renameProject(at: item.path, to: newName) },
                            onReveal: { model.revealInFinder(path: item.path) },
                            onDelete: { model.deleteProject(at: item.path) }
                        )
                        .onAppear {
                            model.loadThumbnailIfNeeded(for: item.path)
                        }
                    }
                }
                .padding(SpacingTokens.lg)
            }
        }
    }
}
