import PhotosUI
import SwiftUI

struct EditorScreen: View {
    @State private var model = PhotoEditorModel()
    @State private var pickedItem: PhotosPickerItem?
    @State private var isShowingPicker = false

    @Namespace private var toolNamespace

    var body: some View {
        NavigationStack {
            PhotoCanvasView(model: model) {
                isShowingPicker = true
            }
            .background(Color.black.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                if model.hasPhoto {
                    bottomDock
                }
            }
            .overlay(alignment: .top) {
                if let status = model.statusMessage {
                    Label(status, systemImage: "checkmark.circle.fill")
                        .font(.subheadline)
                        .bold()
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .glassEffect(.regular, in: .capsule)
                        .padding(.top, 12)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(.snappy(duration: 0.25), value: model.statusMessage)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Chọn ảnh", systemImage: "photo.on.rectangle") {
                        isShowingPicker = true
                    }
                }
                .visibilityPriority(.high)

                if model.hasPhoto {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button("Hoàn tác", systemImage: "arrow.uturn.backward") {
                            model.undo()
                        }
                        .disabled(!model.history.canUndo)

                        Button("Làm lại", systemImage: "arrow.uturn.forward") {
                            model.redo()
                        }
                        .disabled(!model.history.canRedo)
                    }

                    ToolbarOverflowMenu {
                        ShareLink(
                            item: model.shareablePhoto,
                            preview: SharePreview("Ảnh đã chỉnh màu", image: Image(systemName: "photo"))
                        ) {
                            Label("Chia sẻ ảnh gốc", systemImage: "square.and.arrow.up")
                        }

                        Button("Đặt lại toàn bộ", systemImage: "arrow.counterclockwise", role: .destructive) {
                            model.resetAll()
                        }
                        .disabled(!model.hasEdits)

                        Button("Dùng ảnh mẫu", systemImage: "sparkles.rectangle.stack") {
                            Task { await model.loadSamplePhoto() }
                        }
                    }

                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            Task { await model.saveToPhotos() }
                        } label: {
                            if model.isSaving {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Label("Lưu", systemImage: "square.and.arrow.down")
                            }
                        }
                        .buttonStyle(.glassProminent)
                        .disabled(model.isSaving)
                    }
                    .visibilityPriority(.high)
                }
            }
            .photosPicker(
                isPresented: $isShowingPicker,
                selection: $pickedItem,
                matching: .images,
                photoLibrary: .shared()
            )
            .onChange(of: pickedItem) { _, newItem in
                Task {
                    await model.loadPickedItem(newItem)
                    pickedItem = nil
                }
            }
            .alert("Không thể thực hiện", item: $model.errorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .sensoryFeedback(.selection, trigger: model.presetFeedbackTrigger)
            .sensoryFeedback(.success, trigger: model.saveFeedbackTrigger)
        }
    }

    private var bottomDock: some View {
        VStack(spacing: 14) {
            switch model.activeTool {
            case .filters:
                FilterStripView(model: model)
            case .adjust:
                AdjustmentPanelView(model: model)
            }

            toolSwitcher
        }
        .padding(.top, 14)
        .padding(.bottom, 10)
        .glassEffect(.regular, in: ConcentricRectangle())
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
    }

    private var toolSwitcher: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(EditorTool.allCases) { tool in
                    toolButton(for: tool)
                }
            }
        }
    }

    private func toolButton(for tool: EditorTool) -> some View {
        let isSelected = model.activeTool == tool

        return Button {
            withAnimation(.snappy(duration: 0.22)) {
                model.activeTool = tool
            }
        } label: {
            Label(tool.title, systemImage: tool.systemImage)
                .font(.subheadline)
                .bold(isSelected)
                .foregroundStyle(isSelected ? .primary : .secondary)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .contentShape(.capsule)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(.clear)
                            .glassEffect(.regular.interactive(), in: .capsule)
                            .glassEffectID("active-tool", in: toolNamespace)
                    }
                }
        }
        .buttonStyle(.plain)
    }
}
