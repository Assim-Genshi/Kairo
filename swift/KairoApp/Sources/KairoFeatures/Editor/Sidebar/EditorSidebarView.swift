import SwiftUI
import KairoDesignSystem

/// Left zone of the Editor workspace: a single floating island combining the vertical
/// tab rail and the active style/selection inspector separated by a hairline divider.
public struct EditorSidebarView: View {
    @Bindable private var model: EditorModel

    public init(model: EditorModel) {
        self.model = model
    }

    public var body: some View {
        HStack(spacing: 0) {
            EditorSidebarRailView(
                activeTab: $model.activeTab,
                hasSelection: !model.selection.isNone
            ) { tab in
                model.selection = .none
                model.activeTab = tab
            }

            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(width: BorderTokens.hairlineBorder)

            inspectorContent
        }
        .kairoFloatingPanel()
        .padding([.leading, .trailing, .bottom], LayoutTokens.FloatingPanel.outerPadding)
        .frame(width: LayoutTokens.Editor.sidebarTotalWidth)
        .frame(maxHeight: .infinity)
    }

    private var inspectorContent: some View {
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
