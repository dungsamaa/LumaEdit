import SwiftUI

struct PhotoCanvasView: View {
    @Bindable var model: PhotoEditorModel
    let onPickPhoto: () -> Void

    @State private var zoomScale: CGFloat = 1
    @State private var gestureScale: CGFloat = 1

    private var effectiveZoom: CGFloat {
        min(max(zoomScale * gestureScale, 1), 4)
    }

    var body: some View {
        ZStack {
            if let cgImage = model.displayedImage {
                Image(cgImage, scale: 1, label: Text("Ảnh đang chỉnh sửa"))
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(effectiveZoom)
                    .animation(.snappy(duration: 0.2), value: zoomScale)
                    .clipShape(.rect(cornerRadius: 12))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .gesture(magnifyGesture)
                    .onTapGesture(count: 2) {
                        zoomScale = zoomScale > 1 ? 1 : 2
                    }
                    .onLongPressGesture(
                        minimumDuration: 0.12,
                        maximumDistance: 30,
                        pressing: { isPressing in
                            if model.hasEdits {
                                model.isComparingOriginal = isPressing
                            }
                        },
                        perform: {}
                    )
                    .overlay(alignment: .top) {
                        if model.isComparingOriginal {
                            Text("Gốc")
                                .font(.footnote)
                                .bold()
                                .foregroundStyle(.primary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .glassEffect(.regular, in: .capsule)
                                .padding(.top, 16)
                                .transition(.opacity)
                        }
                    }
                    .accessibilityHint("Nhấn giữ để so sánh với ảnh gốc, chạm hai lần để phóng to.")
            } else {
                emptyState
            }

            if model.isLoading {
                ProgressView()
                    .controlSize(.regular)
                    .padding(20)
                    .glassEffect(.regular, in: .circle)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: model.photoRevision) {
            zoomScale = 1
            gestureScale = 1
        }
    }

    private var magnifyGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                gestureScale = value.magnification
            }
            .onEnded { value in
                zoomScale = min(max(zoomScale * value.magnification, 1), 4)
                gestureScale = 1
            }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("LumaEdit", systemImage: "camera.aperture")
        } description: {
            Text("Chọn ảnh để áp nhanh các bộ màu hot trend TikTok và tinh chỉnh ánh sáng gọn nhẹ.")
        } actions: {
            GlassEffectContainer(spacing: 12) {
                HStack(spacing: 12) {
                    Button("Chọn ảnh", systemImage: "photo.on.rectangle", action: onPickPhoto)
                        .buttonStyle(.glassProminent)

                    Button("Ảnh mẫu") {
                        Task { await model.loadSamplePhoto() }
                    }
                    .buttonStyle(.glass)
                }
            }
        }
    }
}
