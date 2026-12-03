import SwiftUI
import KairoDesignSystem

/// Top-Left zone of the 3-row Editor workspace: two separate floating islands
/// (the vertical tab rail island + the active style/selection inspector island).
public struct EditorSidebarView: View {
    @Bindable private var model: EditorModel

    public init(model: EditorModel) {
        self.model = model
    }

    public var body: some View {
        HStack(spacing: LayoutTokens.FloatingPanel.panelGap) {
            EditorSidebarRailView(
                activeTab: $model.activeTab,
                hasSelection: !model.selection.isNone
            ) { tab in
                model.selection = .none
                model.activeTab = tab
            }

            inspectorIsland
        }
        .padding(LayoutTokens.FloatingPanel.outerPadding)
        .frame(width: LayoutTokens.Editor.sidebarTotalWidth)
        .frame(maxHeight: .infinity)
    }

    private var inspectorIsland: some View {
        VStack(spacing: 0) {
            if !model.selection.isNone {
                selectionHeader

                Rectangle()
                    .fill(ColorTokens.borderPrimary)
                    .frame(height: BorderTokens.hairlineBorder)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: SpacingTokens.md) {
                    if model.selection.isNone {
                        activeStyleInspector
                    } else {
                        activeSelectionInspector
                    }
                }
                .padding(LayoutTokens.FloatingPanel.contentPadding)
            }
        }
        .frame(width: LayoutTokens.Editor.sidebarContentWidth)
        .frame(maxHeight: .infinity)
        .kairoFloatingPanel()
    }

    private var selectionHeader: some View {
        HStack(spacing: SpacingTokens.sm) {
            Button {
                model.selection = .none
            } label: {
                HStack(spacing: SpacingTokens.xs) {
                    KairoIconView(.chevronLeft, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs)
                    Text(model.selection.title)
                        .font(TypographyTokens.sectionTitle)
                }
                .foregroundStyle(ColorTokens.contentPrimary)
            }
            .buttonStyle(.plain)
            .kairoCursor(.pointingHand)

            Spacer()

            let deleteCommand = KairoCommandCatalog.command(for: .timelineDeleteSelection)
            KairoButton(
                iconOnlyCommand: deleteCommand,
                variant: .secondary,
                size: .compact
            ) {
                KairoCommandDispatcher.shared.dispatch(deleteCommand.id, editorModel: model)
            }
        }
        .padding(.horizontal, LayoutTokens.FloatingPanel.contentPadding)
        .frame(height: LayoutTokens.Controls.regularHeight)
    }

    @ViewBuilder
    private var activeStyleInspector: some View {
        switch model.activeTab {
        case .canvas:
            CanvasSidebarView(model: model)
        case .cursor:
            CursorSidebarView(model: model)
        case .camera:
            CameraSidebarView(model: model)
        case .captions:
            CaptionsSidebarView(model: model)
        case .audio:
            AudioSidebarView(model: model)
        case .shortcuts:
            ShortcutsSidebarView(model: model)
        case .motion:
            MotionSidebarView(model: model)
        }
    }

    @ViewBuilder
    private var activeSelectionInspector: some View {
        switch model.selection {
        case .none:
            EmptyView()
        case .slice(let id):
            SliceInspectorView(model: model, sliceID: id)
        case .cutSeam(let incomingSliceID):
            CutSeamInspectorView(model: model, incomingSliceID: incomingSliceID)
        case .zoom(let id):
            ZoomInspectorView(model: model, zoomID: id)
        case .mask(let id):
            MaskInspectorView(model: model, maskID: id)
        case .layout(let id):
            LayoutInspectorView(model: model, layoutID: id)
        case .voiceOver(let id):
            VoiceOverInspectorView(model: model, voiceOverID: id)
        }
    }
}
