import SwiftUI
import KairoDesignSystem
import KairoKit

/// Standalone Project Library view allowing users to browse, search, open, rename, or delete `.kairo` projects.
public struct ProjectLibraryView: View {
    @Bindable private var model: ProjectLibraryModel
    private let onOpenProject: (String) -> Void
    private let onOpenFromDisk: () -> Void
    private let onStartNewRecording: () -> Void

    public init(
        model: ProjectLibraryModel,
        onOpenProject: @escaping (String) -> Void,
        onOpenFromDisk: @escaping () -> Void,
        onStartNewRecording: @escaping () -> Void
    ) {
        self.model = model
        self.onOpenProject = onOpenProject
        self.onOpenFromDisk = onOpenFromDisk
        self.onStartNewRecording = onStartNewRecording
    }

    private let columns = [
        GridItem(.adaptive(minimum: LayoutTokens.Editor.libraryCardMinWidth), spacing: SpacingTokens.md)
    ]

    public var body: some View {
        VStack(spacing: 0) {
            headerBar

            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(height: BorderTokens.hairlineBorder)

            if let errorMessage = model.errorMessage {
                HStack(spacing: SpacingTokens.sm) {
                    KairoIconView(.triangleAlert, size: LayoutTokens.Controls.compactIconSize)
                        .foregroundStyle(ColorTokens.accentPrimary)
                    Text(errorMessage)
                        .font(TypographyTokens.caption)
                        .foregroundStyle(ColorTokens.contentPrimary)
                    Spacer()
                }
                .padding(.horizontal, SpacingTokens.lg)
                .padding(.vertical, SpacingTokens.sm)
                .background(ColorTokens.secondary)
            }

            contentArea
        }
        .frame(
            minWidth: LayoutTokens.Editor.libraryMinWidth,
            minHeight: LayoutTokens.Editor.libraryMinHeight
        )
        .background(ColorTokens.primary)
        .onAppear {
            model.refresh()
        }
    }

    private var headerBar: some View {
        HStack(spacing: SpacingTokens.sm) {
            VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
                Text("Kairo Library")
                    .font(TypographyTokens.windowTitle)
                    .foregroundStyle(ColorTokens.contentPrimary)
                Text("\(model.projects.count) recording\(model.projects.count == 1 ? "" : "s")")
                    .font(TypographyTokens.caption)
                    .foregroundStyle(ColorTokens.contentDimmed)
            }

            Spacer(minLength: SpacingTokens.md)

            TextField("Search recordings…", text: $model.searchQuery)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 220)

            Picker("Sort", selection: $model.sortOrder) {
                ForEach(ProjectLibrarySortOrder.allCases, id: \.self) { order in
                    Text(order.label).tag(order)
                }
            }
            .labelsHidden()
            .frame(width: 112)

            KairoButton("Open…", icon: .folderOpen, variant: .secondary, size: .compact) {
                onOpenFromDisk()
            }

            KairoButton("New Recording", icon: .record, variant: .primary, size: .compact) {
                onStartNewRecording()
            }
        }
        .padding(.horizontal, SpacingTokens.lg)
        .padding(.vertical, SpacingTokens.md)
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
                    KairoButton("Open Recording…", icon: .folderOpen, variant: .secondary, size: .compact) {
                        onOpenFromDisk()
                    }
                    KairoButton("New Recording", icon: .record, variant: .primary, size: .compact) {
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
