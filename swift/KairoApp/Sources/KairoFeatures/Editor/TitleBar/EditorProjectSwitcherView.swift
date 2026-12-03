import Foundation
import SwiftUI
import KairoDesignSystem
import KairoKit

/// Centered title-bar menu pill showing the current project name and a dropdown of
/// recent projects (up to `LayoutTokens.Editor.recentProjectsMenuLimit`) plus a
/// "More Projects…" action to open the Project Library.
public struct EditorProjectSwitcherView: View {
    private let model: EditorModel
    private let recentProjectsLoader: @Sendable (Int) -> [ProjectSummaryDto]
    private let onSelectProject: (String) -> Void
    private let onOpenLibrary: () -> Void

    @State private var recentProjects: [ProjectSummaryDto] = []

    public init(
        model: EditorModel,
        recentProjectsLoader: @escaping @Sendable (Int) -> [ProjectSummaryDto] = Self.defaultRecentProjectsLoader,
        onSelectProject: @escaping (String) -> Void,
        onOpenLibrary: @escaping () -> Void
    ) {
        self.model = model
        self.recentProjectsLoader = recentProjectsLoader
        self.onSelectProject = onSelectProject
        self.onOpenLibrary = onOpenLibrary
    }

    public static func defaultRecentProjectsLoader(limit: Int) -> [ProjectSummaryDto] {
        Array(KairoClient.projects().prefix(limit))
    }

    public static func canonicalPath(_ path: String) -> String {
        URL(fileURLWithPath: path).standardizedFileURL.path
    }

    public static func menuLabel(for project: ProjectSummaryDto) -> String {
        let trimmed = project.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = trimmed.isEmpty
            ? URL(fileURLWithPath: project.path).deletingPathExtension().lastPathComponent
            : trimmed
        let duration = EditorTimecodeFormatter.compactDuration(ms: project.durationMs)
        return "\(title) (\(duration))"
    }

    private var currentCanonicalPath: String {
        Self.canonicalPath(model.packagePath)
    }

    private var projectSelectionBinding: Binding<String> {
        Binding(
            get: { currentCanonicalPath },
            set: { selectedPath in
                guard selectedPath != currentCanonicalPath else { return }
                onSelectProject(selectedPath)
            }
        )
    }

    public var body: some View {
        KairoMenuPill(
            model.windowTitle,
            icon: .film,
            accessibilityLabel: "Project: \(model.windowTitle)",
            onHoverChange: { hovering in
                if hovering {
                    refreshRecentProjects()
                }
            }
        ) {
            if recentProjects.isEmpty {
                Text("No Recent Projects")
            } else {
                Picker("Recent Projects", selection: projectSelectionBinding) {
                    ForEach(recentProjects, id: \.path) { project in
                        Text(Self.menuLabel(for: project))
                            .tag(Self.canonicalPath(project.path))
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }

            Divider()

            Button("More Projects…") {
                onOpenLibrary()
            }
        }
        .onAppear {
            refreshRecentProjects()
        }
        .onChange(of: model.packagePath) { _, _ in
            refreshRecentProjects()
        }
    }

    private func refreshRecentProjects() {
        let loader = recentProjectsLoader
        let limit = LayoutTokens.Editor.recentProjectsMenuLimit
        Task.detached(priority: .userInitiated) {
            let loaded = Array(loader(limit).prefix(limit))
            await MainActor.run {
                recentProjects = loaded
            }
        }
    }
}
