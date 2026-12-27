import SwiftUI

struct PhotoCanvasView: View {
    @Bindable var model: PhotoEditorModel
    let onPickPhoto: () -> Void

    @State private var zoomScale: CGFloat = 1
    @State private var gestureScale: CGFloat = 1
    @State private var panOffset: CGSize = .zero
    @State private var gestureOffset: CGSize = .zero
    @State private var canvasSize: CGSize = .zero

    private var effectiveZoom: CGFloat {
        min(max(zoomScale * gestureScale, 1), 4)
    }

    private var effectiveOffset: CGSize {
        guard effectiveZoom > 1 else { return .zero }
        return clampedOffset(
            CGSize(
                width: panOffset.width + gestureOffset.width,
                height: panOffset.height + gestureOffset.height
            ),
            for: effectiveZoom
        )
    }

    var body: some View {
        ZStack {
            if let cgImage = model.displayedImage {
                Image(cgImage, scale: 1, label: Text("Ảnh đang chỉnh sửa"))
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(effectiveZoom)
                    .offset(effectiveOffset)
                    .animation(.snappy(duration: 0.2), value: zoomScale)
                    .clipShape(.rect(cornerRadius: 12))
                    .onGeometryChange(for: CGSize.self) { proxy in
                        proxy.size
                    } action: { newSize in
                        canvasSize = newSize
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .gesture(dragGesture, isEnabled: zoomScale > 1)
                    .simultaneousGesture(magnifyGesture)
                    .onTapGesture(count: 2) {
                        if zoomScale > 1 {
                            resetTransform()
                        } else {
                            zoomScale = 2
                        }
                    }
                    .onLongPressGesture(
                        // Long duration keeps pressing=true for the full hold and resets on finger lift.
                        minimumDuration: 60,
                        maximumDistance: 30,
                        pressing: { isPressing in
                            model.isComparingOriginal = isPressing && model.hasEdits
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
            resetTransform()
        }
    }

    private var magnifyGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                gestureScale = value.magnification
            }
            .onEnded { value in
                let next = min(max(zoomScale * value.magnification, 1), 4)
                gestureScale = 1
                if next <= 1.02 {
                    resetTransform()
                } else {
                    zoomScale = next
                    panOffset = clampedOffset(panOffset, for: next)
                }
            }
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                gestureOffset = value.translation
            }
            .onEnded { value in
                panOffset = clampedOffset(
                    CGSize(
                        width: panOffset.width + value.translation.width,
                        height: panOffset.height + value.translation.height
                    ),
                    for: zoomScale
                )
                gestureOffset = .zero
            }
    }

    private func clampedOffset(_ proposed: CGSize, for scale: CGFloat) -> CGSize {
        let maxX = max(0, (canvasSize.width * (scale - 1)) / 2)
        let maxY = max(0, (canvasSize.height * (scale - 1)) / 2)
        return CGSize(
            width: min(max(proposed.width, -maxX), maxX),
            height: min(max(proposed.height, -maxY), maxY)
        )
    }

    private func resetTransform() {
        zoomScale = 1
        gestureScale = 1
        panOffset = .zero
        gestureOffset = .zero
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
