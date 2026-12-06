import AppKit
import SwiftUI
import KairoDesignSystem
import KairoKit

/// Single recording card inside the Project Library grid with thumbnail preview, metadata, and context menu.
public struct ProjectLibraryCardView: View {
    private let project: ProjectSummaryDto
    private let thumbnail: NSImage?
    private let onOpen: () -> Void
    private let onRename: (String) -> Void
    private let onReveal: () -> Void
    private let onDelete: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false
    @State private var isRenaming = false
    @State private var renameDraft = ""
    @State private var showDeleteConfirmation = false

    public init(
        project: ProjectSummaryDto,
        thumbnail: NSImage?,
        onOpen: @escaping () -> Void,
        onRename: @escaping (String) -> Void,
        onReveal: @escaping () -> Void,
        onDelete: @escaping () -> Void
    ) {
        self.project = project
        self.thumbnail = thumbnail
        self.onOpen = onOpen
        self.onRename = onRename
        self.onReveal = onReveal
        self.onDelete = onDelete
    }

    private var modifiedText: String {
        let date = Date(timeIntervalSince1970: TimeInterval(project.modifiedEpochMs) / 1000.0)
        return Self.dateFormatter.localizedString(for: date, relativeTo: Date())
    }

    private static let dateFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter
    }()

    public var body: some View {
        let outerRadius = LayoutTokens.FloatingPanel.cornerRadius
        let cardPadding = SpacingTokens.sm
        let thumbnailRadius = RadiusTokens.concentricInner(outer: outerRadius, padding: cardPadding)

        VStack(alignment: .leading, spacing: SpacingTokens.sm) {
            ColorTokens.editorStageBackground
                .aspectRatio(LayoutTokens.Editor.libraryCardThumbnailAspectRatio, contentMode: .fit)
                .overlay {
                    if let thumbnail {
                        Image(nsImage: thumbnail)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } else {
                        KairoIconView(.film, size: LayoutTokens.Controls.regularIconSize)
                            .foregroundStyle(ColorTokens.contentDimmed)
                    }
                }
                .clipped()
                .overlay(alignment: .bottomTrailing) {
                    Text(EditorTimecodeFormatter.compactDuration(ms: project.durationMs))
                        .font(TypographyTokens.monoSmall)
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, SpacingTokens.sm)
                        .padding(.vertical, SpacingTokens.xxs)
                        .background(ColorTokens.pickerDim)
                        .clipShape(.rect(cornerRadius: RadiusTokens.xs, style: .continuous))
                        .padding(SpacingTokens.sm)
                }
                .clipShape(.rect(cornerRadius: thumbnailRadius, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: thumbnailRadius, style: .continuous)
                        .strokeBorder(ColorTokens.borderPrimary, lineWidth: BorderTokens.hairlineBorder)
                }

            HStack(alignment: .center, spacing: SpacingTokens.sm) {
                VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
                    if isRenaming {
                        TextField("Project Name", text: $renameDraft)
                            .textFieldStyle(.roundedBorder)
                            .font(TypographyTokens.controlLabelCompact)
                            .onSubmit {
                                commitRename()
                            }
                            .onExitCommand {
                                isRenaming = false
                            }
                    } else {
                        Text(project.name)
                            .font(TypographyTokens.sectionTitle)
                            .foregroundStyle(ColorTokens.contentPrimary)
                            .lineLimit(1)
                    }

                    Text(modifiedText)
                        .font(TypographyTokens.caption)
                        .foregroundStyle(ColorTokens.contentDimmed)
                        .lineLimit(1)
                }

                Spacer(minLength: SpacingTokens.xs)

                Menu {
                    Button("Open in Editor", action: onOpen)
                    Button("Rename…") {
                        renameDraft = project.name
                        isRenaming = true
                    }
                    Button("Reveal in Finder", action: onReveal)
                    Divider()
                    Button("Delete", role: .destructive) {
                        showDeleteConfirmation = true
                    }
                } label: {
                    KairoIconView(.sliders, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs)
                        .foregroundStyle(ColorTokens.contentSecondary)
                        .frame(width: LayoutTokens.Controls.compactHeight - SpacingTokens.xs, height: LayoutTokens.Controls.compactHeight - SpacingTokens.xs)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .accessibilityLabel("Project Actions")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(cardPadding)
        .background {
            ZStack {
                ColorTokens.sidebarColor
                ColorTokens.secondaryHover.opacity(isHovered ? 1.0 : 0.0)
            }
        }
        .clipShape(.rect(cornerRadius: outerRadius, style: .continuous))
        .kairoReflectionBorder(
            cornerRadius: outerRadius,
            bottom: isHovered ? ColorTokens.borderAccent : ColorTokens.borderPrimary
        )
        .background {
            RoundedRectangle(cornerRadius: outerRadius, style: .continuous)
                .fill(ColorTokens.sidebarColor)
                .shadow(
                    color: ColorTokens.shadowFloatingPanel,
                    radius: ShadowTokens.floatingPanelBlur,
                    y: ShadowTokens.floatingPanelOffsetY
                )
                .allowsHitTesting(false)
        }
        .contentShape(.rect(cornerRadius: outerRadius, style: .continuous))
        .onTapGesture {
            guard !isRenaming else { return }
            onOpen()
        }
        .onHover { hovering in
            isHovered = hovering
        }
        .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
        .contextMenu {
            Button("Open in Editor", action: onOpen)
            Button("Rename…") {
                renameDraft = project.name
                isRenaming = true
            }
            Button("Reveal in Finder", action: onReveal)
            Divider()
            Button("Delete", role: .destructive) {
                showDeleteConfirmation = true
            }
        }
        .confirmationDialog(
            "Delete “\(project.name)”?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Project", role: .destructive, action: onDelete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the .kairo package from disk and cannot be undone.")
        }
    }

    private func commitRename() {
        let next = renameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        isRenaming = false
        if !next.isEmpty, next != project.name {
            onRename(next)
        }
    }
}
